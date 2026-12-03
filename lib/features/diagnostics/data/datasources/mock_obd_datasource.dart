import 'dart:async';
import 'dart:math';
import '../models/telemetry_snapshot_model.dart';
import '../models/dtc_fault_model.dart';
import '../models/measured_evidence_model.dart';
import '../../domain/entities/connection_status.dart';
import '../../domain/entities/telemetry_snapshot.dart';
import 'simulation_scenario_catalog.dart';

class MockObdDataSource {
  final _random = Random();
  Timer? _timer;
  late final StreamController<TelemetrySnapshotModel> _telemetryController =
      StreamController<TelemetrySnapshotModel>.broadcast(
    onListen: _startSimulationIfNotRunning,
    onCancel: () {
      if (!_telemetryController.hasListener) {
        stopSimulation();
      }
    },
  );
  final _connectionController = StreamController<ConnectionStatus>.broadcast();

  ConnectionStatus _status = ConnectionStatus.connected;
  String _scenarioKey = SimulationScenarioCatalog.defaultKey;
  TelemetrySnapshotModel? _latestSnapshot;
  double _rpm = 780.0;
  double _speed = 0.0;
  double _coolant = 96.0;
  double _voltage = 13.8;
  double _load = 20.0;
  int _ticks = 0;
  bool _shouldFailNextScan = false;
  bool _enableFluctuation;

  MockObdDataSource({
    bool enableFluctuation = false,
    String initialScenarioKey = SimulationScenarioCatalog.defaultKey,
  })  : _enableFluctuation = enableFluctuation,
        _scenarioKey = initialScenarioKey;

  String get activeScenarioKey => _scenarioKey;

  Stream<TelemetrySnapshotModel> get telemetryStream => _telemetryController.stream;

  Stream<ConnectionStatus> get connectionStatusStream async* {
    yield _status;
    yield* _connectionController.stream;
  }

  void setShouldFailNextScan(bool fail) {
    _shouldFailNextScan = fail;
  }

  void setFluctuationEnabled(bool enabled) {
    _enableFluctuation = enabled;
  }

  void setScenario(String scenarioKey) {
    _scenarioKey = scenarioKey;
    final preset = SimulationScenarioCatalog.byKey(scenarioKey);
    _rpm = preset.baseRpm;
    _speed = preset.baseSpeed;
    _coolant = preset.baseCoolantC;
    _voltage = preset.baseVoltage;
    _load = preset.baseLoadPercent;
    final snapshot = TelemetrySnapshotModel(
      engineRpm: _rpm,
      vehicleSpeedKmH: _speed,
      coolantTempC: _coolant,
      batteryVoltage: _voltage,
      engineLoadPercent: _load,
      shortTermFuelTrimPercent: preset.stftPercent,
      longTermFuelTrimPercent: preset.ltftPercent,
      timestamp: DateTime.now(),
      source: TelemetrySource.simulator,
    );
    _latestSnapshot = snapshot;
    if (_telemetryController.hasListener) {
      _telemetryController.add(snapshot);
    }
  }

  void _startSimulationIfNotRunning() {
    if (_timer != null && _timer!.isActive) return;

    _status = ConnectionStatus.connected;
    _connectionController.add(_status);

    _timer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      _ticks++;
      final preset = SimulationScenarioCatalog.byKey(_scenarioKey);
      if (!_enableFluctuation || _ticks <= 1) {
        _rpm = preset.baseRpm;
        _coolant = _scenarioKey == SimulationScenarioCatalog.defaultKey
            ? 96.0
            : preset.baseCoolantC;
        _voltage = _scenarioKey == SimulationScenarioCatalog.defaultKey
            ? 13.8
            : preset.baseVoltage;
        _speed = preset.baseSpeed;
        _load = preset.baseLoadPercent;
      } else {
        // Smooth temporary driving demo wave (~4s ramp up, ~4s coast down) for UI preview.
        final wave = 0.5 - 0.5 * cos((_ticks - 1) * 0.08);
        final pulse = 0.5 - 0.5 * cos((_ticks - 1) * 0.03);
        final blended = (wave * 0.85) + (pulse * 0.15);

        _rpm = preset.baseRpm +
            (blended * preset.peakRpmDelta) +
            (_random.nextDouble() * 80 - 40);
        _speed = preset.baseSpeed +
            (blended * preset.peakSpeed) +
            (_random.nextDouble() * 3 - 1.5);
        _load = preset.baseLoadPercent +
            (blended * 55.0) +
            (_random.nextDouble() * 4 - 2);
        _voltage = preset.baseVoltage + (_random.nextDouble() * 0.4 - 0.2);
        _coolant = preset.baseCoolantC +
            (blended * preset.coolantSwingC) +
            (_random.nextDouble() * 0.4 - 0.2);
      }

      final snapshot = TelemetrySnapshotModel(
        engineRpm: _rpm.clamp(650.0, 6500.0),
        vehicleSpeedKmH: _speed.clamp(0.0, 180.0),
        coolantTempC: _coolant,
        batteryVoltage: _voltage,
        engineLoadPercent: _load.clamp(10.0, 100.0),
        shortTermFuelTrimPercent: preset.stftPercent,
        longTermFuelTrimPercent: preset.ltftPercent,
        timestamp: DateTime.now(),
        source: TelemetrySource.simulator,
      );
      _latestSnapshot = snapshot;
      _telemetryController.add(snapshot);
    });
  }

  Future<List<DtcFaultModel>> fetchSimulatedDtcs() async {
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (_shouldFailNextScan) {
      _shouldFailNextScan = false;
      throw Exception('ELM327 BUS BUSY: Frame reception timed out');
    }

    return SimulationScenarioCatalog.byKey(_scenarioKey).dtcs;
  }

  Future<MeasuredEvidenceModel> fetchMeasuredEvidence(List<String> detectedDtcs) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final preset = SimulationScenarioCatalog.byKey(_scenarioKey);
    final live = _latestSnapshot;
    final useLiveReadings = live != null;
    final isDefaultBaseline = _scenarioKey == SimulationScenarioCatalog.defaultKey;

    return MeasuredEvidenceModel(
      detectedDtcs: detectedDtcs,
      coolantTempC: useLiveReadings
          ? live.coolantTempC
          : preset.baseCoolantC,
      batteryVoltage: useLiveReadings
          ? live.batteryVoltage
          : preset.baseVoltage,
      engineRpm: useLiveReadings
          ? live.engineRpm
          : (isDefaultBaseline ? 2150.0 : preset.baseRpm),
      vehicleSpeedKmH: useLiveReadings
          ? live.vehicleSpeedKmH
          : (isDefaultBaseline ? 68.0 : preset.baseSpeed),
      engineLoadPercent: useLiveReadings
          ? live.engineLoadPercent
          : (isDefaultBaseline ? 58.5 : preset.baseLoadPercent),
      shortTermFuelTrimPercent: preset.stftPercent,
      longTermFuelTrimPercent: preset.ltftPercent,
      measuredAt: DateTime.now(),
    );
  }

  void stopSimulation() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> dispose() async {
    stopSimulation();
    if (!_telemetryController.isClosed) {
      await _telemetryController.close();
    }
    if (!_connectionController.isClosed) {
      await _connectionController.close();
    }
  }
}
