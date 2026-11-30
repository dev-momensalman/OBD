import 'dart:async';
import 'package:obd_vision/core/errors/failures.dart';
import 'package:obd_vision/core/utils/result.dart';
import '../../domain/entities/ai_scenario.dart';
import '../../domain/entities/connection_status.dart';
import '../../domain/entities/dtc_fault.dart';
import '../../domain/entities/measured_evidence.dart';
import '../../domain/entities/telemetry_snapshot.dart';
import '../../domain/repositories/i_obd_repository.dart';
import '../datasources/ble_obd_datasource.dart';
import '../datasources/mock_obd_datasource.dart';
import '../datasources/simulation_scenario_catalog.dart';

class ObdRepositoryImpl implements IObdRepository {
  final MockObdDataSource _mockDataSource;
  final BleObdDataSource? _bleDataSource;

  bool _usePhysicalBle = false;

  late final StreamController<TelemetrySnapshot> _telemetryController =
      StreamController<TelemetrySnapshot>.broadcast(
    onListen: _startTelemetryForwarding,
    onCancel: _stopTelemetryForwardingIfUnused,
  );
  late final StreamController<ConnectionStatus> _connectionController =
      StreamController<ConnectionStatus>.broadcast(
    onListen: _startConnectionForwarding,
    onCancel: _stopConnectionForwardingIfUnused,
  );

  StreamSubscription<dynamic>? _telemetrySub;
  StreamSubscription<ConnectionStatus>? _connectionSub;

  ObdRepositoryImpl({
    required MockObdDataSource mockDataSource,
    BleObdDataSource? bleDataSource,
  })  : _mockDataSource = mockDataSource,
        _bleDataSource = bleDataSource;

  bool get isPhysicalBle => _usePhysicalBle;

  void _startTelemetryForwarding() {
    _telemetrySub?.cancel();
    final ble = _bleDataSource;
    if (_usePhysicalBle && ble != null) {
      _telemetrySub = ble.telemetryStream.listen((model) {
        if (!_telemetryController.isClosed) {
          _telemetryController.add(model.toEntity());
        }
      });
    } else {
      _telemetrySub = _mockDataSource.telemetryStream.listen((model) {
        if (!_telemetryController.isClosed) {
          _telemetryController.add(model.toEntity());
        }
      });
    }
  }

  void _stopTelemetryForwardingIfUnused() {
    if (!_telemetryController.hasListener) {
      _telemetrySub?.cancel();
      _telemetrySub = null;
    }
  }

  void _startConnectionForwarding() {
    _connectionSub?.cancel();
    final ble = _bleDataSource;
    if (_usePhysicalBle && ble != null) {
      _connectionSub = ble.connectionStatusStream.listen((status) {
        if (!_connectionController.isClosed) {
          _connectionController.add(status);
        }
      });
    } else {
      _connectionSub = _mockDataSource.connectionStatusStream.listen((status) {
        if (!_connectionController.isClosed) {
          _connectionController.add(status);
        }
      });
    }
  }

  void _stopConnectionForwardingIfUnused() {
    if (!_connectionController.hasListener) {
      _connectionSub?.cancel();
      _connectionSub = null;
    }
  }

  void _resyncActiveStreams() {
    if (_telemetryController.hasListener) {
      _startTelemetryForwarding();
    }
    if (_connectionController.hasListener) {
      _startConnectionForwarding();
    }
  }

  @override
  Stream<TelemetrySnapshot> streamLiveTelemetry() =>
      _telemetryController.stream;

  @override
  Stream<ConnectionStatus> get connectionStatusStream async* {
    if (_usePhysicalBle && _bleDataSource != null) {
      yield _bleDataSource.currentStatus;
    } else {
      yield ConnectionStatus.connected;
    }
    yield* _connectionController.stream;
  }

  @override
  Future<Result<List<DtcFault>, Failure>> scanActiveFaultCodes() async {
    try {
      final models = _usePhysicalBle && _bleDataSource != null
          ? await _bleDataSource.fetchDtcs()
          : await _mockDataSource.fetchSimulatedDtcs();
      final entities = models.map((m) => m.toEntity()).toList();
      return Success(entities);
    } catch (e) {
      if (_usePhysicalBle) {
        return Err(BluetoothFailure('ESP32 BLE DTC scan failed: $e'));
      }
      return Err(ObdProtocolFailure('Failed to scan active fault codes: $e'));
    }
  }

  @override
  Future<Result<MeasuredEvidence, Failure>> getMeasuredEvidence(
    List<String> detectedDtcs,
  ) async {
    try {
      final model = _usePhysicalBle && _bleDataSource != null
          ? await _bleDataSource.fetchMeasuredEvidence(detectedDtcs)
          : await _mockDataSource.fetchMeasuredEvidence(detectedDtcs);
      return Success(model.toEntity());
    } catch (e) {
      if (_usePhysicalBle) {
        return Err(BluetoothFailure('ESP32 BLE telemetry fetch failed: $e'));
      }
      return Err(ObdProtocolFailure('Failed to fetch measured evidence: $e'));
    }
  }

  @override
  Future<Result<void, Failure>> toggleConnection({
    required bool usePhysicalBle,
  }) async {
    if (!usePhysicalBle) {
      _usePhysicalBle = false;
      await _bleDataSource?.disconnect(silent: true);
      _resyncActiveStreams();
      if (!_connectionController.isClosed) {
        _connectionController.add(ConnectionStatus.connected);
      }
      return const Success(null);
    }

    final ble = _bleDataSource;
    if (ble == null) {
      return const Err(
        BluetoothFailure('Physical BLE datasource is not configured.'),
      );
    }

    try {
      await ble.connectToAdapter();
      _usePhysicalBle = true;
      _resyncActiveStreams();
      return const Success(null);
    } catch (e) {
      _usePhysicalBle = false;
      _resyncActiveStreams();
      return Err(
        BluetoothFailure('Failed to connect to ESP32 OBD-II adapter: $e'),
      );
    }
  }

  @override
  Future<Result<List<BleDiscoveredDevice>, Failure>> scanForBleAdapters() async {
    final ble = _bleDataSource;
    if (ble == null) {
      return const Err(
        BluetoothFailure('Physical BLE datasource is not configured.'),
      );
    }
    try {
      final devices = await ble.scanForAdapters();
      return Success(devices);
    } catch (e) {
      return Err(BluetoothFailure('BLE adapter scan failed: $e'));
    }
  }

  @override
  void setPreferredBleDeviceId(String deviceId) {
    _bleDataSource?.setPreferredDeviceId(deviceId);
  }

  @override
  String get activeSimulationScenarioKey => _mockDataSource.activeScenarioKey;

  @override
  List<AiScenario> get availableSimulationScenarios => [
        SimulationScenarioCatalog.defaultDemoPreset.metadata,
        ...SimulationScenarioCatalog.allScenarios,
      ];

  @override
  void setSimulationScenario(String key) {
    _mockDataSource.setScenario(key);
  }
}
