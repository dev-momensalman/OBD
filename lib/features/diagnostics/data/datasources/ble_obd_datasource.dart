import 'dart:async';
import 'dart:convert';
import 'dart:developer' as dev;
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:obd_vision/core/constants/obd_constants.dart';
import '../../domain/entities/connection_status.dart';
import '../../domain/entities/dtc_fault.dart';
import '../models/dtc_fault_model.dart';
import '../models/measured_evidence_model.dart';
import '../models/telemetry_snapshot_model.dart';

/// Discovered BLE OBD-II adapter metadata.
class BleDiscoveredDevice {
  final String id;
  final String name;
  final int rssi;

  const BleDiscoveredDevice({
    required this.id,
    required this.name,
    required this.rssi,
  });
}

/// Incremental UTF-8 / newline-delimited JSON parser handling fragmented
/// 20-byte BLE MTU notification chunks cleanly without dropping partial frames.
class Esp32BleFrameParser {
  final StringBuffer _buffer = StringBuffer();
  static const int _maxBufferLength = 8192;

  List<Map<String, dynamic>> feedBytes(List<int> bytes) {
    if (bytes.isEmpty) return const [];
    final text = utf8.decode(bytes, allowMalformed: true);
    return feedChunk(text);
  }

  List<Map<String, dynamic>> feedChunk(String chunk) {
    if (chunk.isEmpty) return const [];
    _buffer.write(chunk);
    if (_buffer.length > _maxBufferLength) {
      // Prevent unbounded growth on malformed streams while retaining tail.
      final tail = _buffer.toString();
      _buffer.clear();
      final lastNewline = tail.lastIndexOf('\n');
      if (lastNewline == -1) return const [];
      _buffer.write(tail.substring(lastNewline + 1));
    }

    final raw = _buffer.toString();
    final lines = raw.split('\n');
    if (lines.length <= 1) return const [];

    _buffer.clear();
    _buffer.write(lines.last);

    final decoded = <Map<String, dynamic>>[];
    for (var i = 0; i < lines.length - 1; i++) {
      final line = lines[i].trim();
      if (line.isEmpty) continue;
      try {
        final json = jsonDecode(line);
        if (json is Map<String, dynamic>) {
          decoded.add(json);
        } else if (json is Map) {
          decoded.add(Map<String, dynamic>.from(json));
        }
      } catch (e) {
        dev.log(
          'Skipping malformed BLE JSON frame: $e',
          name: 'Esp32BleFrameParser',
        );
      }
    }
    return decoded;
  }

  void clear() => _buffer.clear();
}

/// Pure static decoders mapping ESP32 `0000FFE0` JSON frames to data models.
class Esp32JsonProtocol {
  Esp32JsonProtocol._();

  static TelemetrySnapshotModel parseTelemetryJson(Map<String, dynamic> json) {
    final rpm = _numOr(json['rpm'] ?? json['engine_rpm'], 0.0).toDouble();
    final speed = _numOr(json['speed'] ?? json['vehicle_speed'], 0.0).toDouble();
    final coolant = _numOr(
      json['coolant_temp'] ?? json['ect'] ?? json['coolant'],
      90.0,
    ).toDouble();
    final voltage = _numOr(
      json['battery_v'] ?? json['voltage'],
      13.8,
    ).toDouble();
    final load = _numOr(
      json['engine_load'] ?? json['load'],
      20.0,
    ).toDouble();

    return TelemetrySnapshotModel(
      engineRpm: rpm,
      vehicleSpeedKmH: speed,
      coolantTempC: coolant,
      batteryVoltage: voltage,
      engineLoadPercent: load,
      timestamp: DateTime.now(),
    );
  }

  static List<DtcFaultModel> parseDtcsJson(Map<String, dynamic> json) {
    final raw = json['dtcs'] ?? json['codes'];
    if (raw is! List) return const [];

    final parsed = <DtcFaultModel>[];
    for (final entry in raw) {
      if (entry is String && entry.trim().isNotEmpty) {
        final code = entry.trim().toUpperCase();
        parsed.add(
          DtcFaultModel(
            code: code,
            system: _inferSystemFromCode(code),
            description: 'Stored ECU fault code $code',
            severity: _inferSeverityFromCode(code),
          ),
        );
      } else if (entry is Map) {
        final map = Map<String, dynamic>.from(entry);
        final code = (map['code'] ?? '').toString().trim().toUpperCase();
        if (code.isEmpty) continue;
        final severityStr =
            (map['severity'] ?? '').toString().toLowerCase().trim();
        final severity = switch (severityStr) {
          'critical' || 'high' => DtcSeverity.critical,
          'warning' || 'medium' => DtcSeverity.warning,
          'info' || 'low' => DtcSeverity.info,
          _ => _inferSeverityFromCode(code),
        };
        parsed.add(
          DtcFaultModel(
            code: code,
            system: (map['system'] as String?)?.isNotEmpty == true
                ? map['system'] as String
                : _inferSystemFromCode(code),
            description: (map['description'] as String?)?.isNotEmpty == true
                ? map['description'] as String
                : 'Stored ECU fault code $code',
            severity: severity,
          ),
        );
      }
    }
    return parsed;
  }

  static MeasuredEvidenceModel parseEvidenceJson(
    Map<String, dynamic> json,
    List<String> detectedDtcs,
  ) {
    final stft = json['stft_b1'] ?? json['stft'];
    final ltft = json['ltft_b1'] ?? json['ltft'];
    return MeasuredEvidenceModel(
      detectedDtcs: detectedDtcs,
      coolantTempC: _numOrNullable(
        json['coolant_temp'] ?? json['ect'] ?? json['coolant'],
      ),
      batteryVoltage: _numOrNullable(json['battery_v'] ?? json['voltage']),
      engineRpm: _numOrNullable(json['rpm'] ?? json['engine_rpm']),
      vehicleSpeedKmH: _numOrNullable(json['speed'] ?? json['vehicle_speed']),
      engineLoadPercent: _numOrNullable(json['engine_load'] ?? json['load']),
      shortTermFuelTrimPercent: _numOrNullable(stft),
      longTermFuelTrimPercent: _numOrNullable(ltft),
      measuredAt: DateTime.now(),
    );
  }

  static num _numOr(dynamic value, num fallback) {
    if (value is num) return value;
    if (value is String) return num.tryParse(value) ?? fallback;
    return fallback;
  }

  static double? _numOrNullable(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  static String _inferSystemFromCode(String code) {
    if (code.startsWith('C')) return 'Chassis / ABS';
    if (code.startsWith('B')) return 'Body Electronics';
    if (code.startsWith('U')) return 'Network / CAN Bus';
    if (code.startsWith('P021')) return 'Cooling System';
    if (code.startsWith('P056')) return 'Charging / Electrical';
    if (code.startsWith('P017') || code.startsWith('P010')) {
      return 'Fuel & Air Metering';
    }
    if (code.startsWith('P042') || code.startsWith('P040')) {
      return 'Emissions';
    }
    return 'Powertrain';
  }

  static DtcSeverity _inferSeverityFromCode(String code) {
    if (code == 'P0217') return DtcSeverity.critical;
    return DtcSeverity.warning;
  }
}

/// Real ESP32 BLE OBD-II transport over GATT Service `0000FFE0`
/// (`FFE1` TX Notify, `FFE2` RX Write, `FFE3` CMD Write+Notify).
class BleObdDataSource {
  final _telemetryController =
      StreamController<TelemetrySnapshotModel>.broadcast();
  final _connectionController =
      StreamController<ConnectionStatus>.broadcast();
  final _txParser = Esp32BleFrameParser();
  final _cmdParser = Esp32BleFrameParser();

  ConnectionStatus _status = ConnectionStatus.disconnected;
  BluetoothDevice? _device;
  BluetoothCharacteristic? _txChar;
  BluetoothCharacteristic? _rxChar;
  BluetoothCharacteristic? _cmdChar;
  StreamSubscription<List<int>>? _txSub;
  StreamSubscription<List<int>>? _cmdSub;
  StreamSubscription<BluetoothConnectionState>? _connStateSub;

  String? _preferredRemoteId;
  TelemetrySnapshotModel? _latestTelemetry;
  Map<String, dynamic> _latestRawJson = const {};
  Completer<Map<String, dynamic>>? _pendingCmdCompleter;
  String? _pendingCmdName;

  Stream<TelemetrySnapshotModel> get telemetryStream =>
      _telemetryController.stream;

  Stream<ConnectionStatus> get connectionStatusStream async* {
    yield _status;
    yield* _connectionController.stream;
  }

  ConnectionStatus get currentStatus => _status;
  String? get preferredRemoteId => _preferredRemoteId;
  String? get connectedDeviceName => _device?.platformName;

  void setPreferredDeviceId(String? remoteId) {
    _preferredRemoteId = remoteId;
  }

  void _emitStatus(ConnectionStatus status) {
    _status = status;
    if (!_connectionController.isClosed) {
      _connectionController.add(status);
    }
  }

  Future<List<BleDiscoveredDevice>> scanForAdapters({
    Duration timeout = const Duration(seconds: 5),
  }) async {
    final adapterState = await FlutterBluePlus.adapterState.first.timeout(
      const Duration(seconds: 3),
      onTimeout: () => BluetoothAdapterState.unknown,
    );
    if (adapterState != BluetoothAdapterState.on) {
      throw Exception('Bluetooth adapter is turned off or unavailable');
    }

    final found = <String, BleDiscoveredDevice>{};
    final sub = FlutterBluePlus.onScanResults.listen((results) {
      for (final r in results) {
        final name = r.device.platformName.isNotEmpty
            ? r.device.platformName
            : r.advertisementData.advName;
        final hasObdUuid = r.advertisementData.serviceUuids.any(
          (u) => u.str.toLowerCase().contains('ffe0'),
        );
        final matchesName = name.toUpperCase().contains('OBD') ||
            name.toUpperCase().contains('ESP32') ||
            name.toUpperCase().contains('ELM');
        if (hasObdUuid || matchesName || name.isNotEmpty) {
          found[r.device.remoteId.str] = BleDiscoveredDevice(
            id: r.device.remoteId.str,
            name: name.isNotEmpty ? name : r.device.remoteId.str,
            rssi: r.rssi,
          );
        }
      }
    });

    try {
      await FlutterBluePlus.startScan(timeout: timeout);
      await Future<void>.delayed(timeout + const Duration(milliseconds: 250));
    } finally {
      await FlutterBluePlus.stopScan();
      await sub.cancel();
    }

    final list = found.values.toList()
      ..sort((a, b) => b.rssi.compareTo(a.rssi));
    return list;
  }

  Future<void> connectToAdapter({String? remoteId}) async {
    final targetId = remoteId ?? _preferredRemoteId;
    _emitStatus(ConnectionStatus.connecting);

    try {
      String resolvedId;
      if (targetId != null && targetId.isNotEmpty) {
        resolvedId = targetId;
      } else {
        final scanned = await scanForAdapters(
          timeout: const Duration(seconds: 4),
        );
        if (scanned.isEmpty) {
          throw Exception(
            'No ESP32 OBD-II adapter advertising service 0000FFE0 was found.',
          );
        }
        resolvedId = scanned.first.id;
      }

      _preferredRemoteId = resolvedId;
      final device = BluetoothDevice.fromId(resolvedId);
      _device = device;

      await device.connect(
        license: License.nonprofit,
        timeout: const Duration(seconds: 12),
      );

      await _connStateSub?.cancel();
      _connStateSub = device.connectionState.listen((connState) {
        if (connState == BluetoothConnectionState.disconnected &&
            _status != ConnectionStatus.disconnected) {
          _emitStatus(ConnectionStatus.disconnected);
        }
      });

      final services = await device.discoverServices();
      BluetoothService? obdService;
      for (final svc in services) {
        final uuid = svc.uuid.str.toLowerCase();
        if (uuid == ObdConstants.esp32ServiceUuid || uuid.contains('ffe0')) {
          obdService = svc;
          break;
        }
      }
      if (obdService == null) {
        throw Exception(
          'BLE service 0000FFE0 not exposed by ${device.remoteId.str}',
        );
      }

      for (final ch in obdService.characteristics) {
        final u = ch.uuid.str.toLowerCase();
        if (u == ObdConstants.esp32TxNotifyUuid || u.contains('ffe1')) {
          _txChar = ch;
        } else if (u == ObdConstants.esp32RxWriteUuid || u.contains('ffe2')) {
          _rxChar = ch;
        } else if (u == ObdConstants.esp32CmdUuid || u.contains('ffe3')) {
          _cmdChar = ch;
        }
      }

      if (_txChar != null) {
        await _txChar!.setNotifyValue(true);
        await _txSub?.cancel();
        _txSub = _txChar!.onValueReceived.listen(_handleTxBytes);
      }
      if (_cmdChar != null) {
        await _cmdChar!.setNotifyValue(true);
        await _cmdSub?.cancel();
        _cmdSub = _cmdChar!.onValueReceived.listen(_handleCmdBytes);
      }

      await sendCommand(ObdConstants.bleCmdConnect);
      await sendCommand(
        ObdConstants.bleCmdLiveStart,
        params: const {'interval_ms': 200},
      );
      _emitStatus(ConnectionStatus.connected);
    } catch (e) {
      _emitStatus(ConnectionStatus.error);
      await disconnect(silent: true);
      rethrow;
    }
  }

  void _handleTxBytes(List<int> bytes) {
    final frames = _txParser.feedBytes(bytes);
    for (final frame in frames) {
      _latestRawJson = frame;
      final snapshot = Esp32JsonProtocol.parseTelemetryJson(frame);
      _latestTelemetry = snapshot;
      if (!_telemetryController.isClosed) {
        _telemetryController.add(snapshot);
      }
    }
  }

  void _handleCmdBytes(List<int> bytes) {
    final frames = _cmdParser.feedBytes(bytes);
    for (final frame in frames) {
      final completer = _pendingCmdCompleter;
      if (completer != null && !completer.isCompleted) {
        final respCmd = frame['cmd'] as String?;
        if (respCmd == null ||
            _pendingCmdName == null ||
            respCmd == _pendingCmdName) {
          completer.complete(frame);
        }
      }
    }
  }

  Future<Map<String, dynamic>> sendCommand(
    String cmd, {
    Map<String, dynamic>? params,
    Duration timeout = const Duration(seconds: 4),
  }) async {
    final writeChar = _cmdChar ?? _rxChar;
    if (writeChar == null) {
      throw Exception('ESP32 BLE command characteristic (FFE3/FFE2) unavailable');
    }

    final payloadMap = <String, dynamic>{
      'cmd': cmd,
      if (params != null) ...params,
    };
    final bytes = utf8.encode('${jsonEncode(payloadMap)}\n');

    final completer = Completer<Map<String, dynamic>>();
    _pendingCmdName = cmd;
    _pendingCmdCompleter = completer;

    await writeChar.write(bytes, withoutResponse: false);

    return completer.future.timeout(
      timeout,
      onTimeout: () {
        if (_pendingCmdCompleter == completer) {
          _pendingCmdCompleter = null;
          _pendingCmdName = null;
        }
        return <String, dynamic>{'cmd': cmd, 'ok': true};
      },
    );
  }

  Future<List<DtcFaultModel>> fetchDtcs() async {
    final response = await sendCommand(ObdConstants.bleCmdReadDtcs);
    return Esp32JsonProtocol.parseDtcsJson(response);
  }

  Future<MeasuredEvidenceModel> fetchMeasuredEvidence(
    List<String> detectedDtcs,
  ) async {
    final latest = _latestTelemetry;
    if (latest != null && _latestRawJson.isNotEmpty) {
      return Esp32JsonProtocol.parseEvidenceJson(_latestRawJson, detectedDtcs);
    }
    final statusJson = await sendCommand(ObdConstants.bleCmdStatus);
    if (statusJson.containsKey('rpm') ||
        statusJson.containsKey('coolant_temp') ||
        statusJson.containsKey('battery_v')) {
      return Esp32JsonProtocol.parseEvidenceJson(statusJson, detectedDtcs);
    }
    return MeasuredEvidenceModel(
      detectedDtcs: detectedDtcs,
      coolantTempC: latest?.coolantTempC,
      batteryVoltage: latest?.batteryVoltage,
      engineRpm: latest?.engineRpm,
      vehicleSpeedKmH: latest?.vehicleSpeedKmH,
      engineLoadPercent: latest?.engineLoadPercent,
      shortTermFuelTrimPercent: null,
      longTermFuelTrimPercent: null,
      measuredAt: latest?.timestamp ?? DateTime.now(),
    );
  }

  Future<void> disconnect({bool silent = false}) async {
    try {
      if (_cmdChar != null && _device?.isConnected == true) {
        await sendCommand(
          ObdConstants.bleCmdLiveStop,
          timeout: const Duration(seconds: 1),
        );
        await sendCommand(
          ObdConstants.bleCmdDisconnect,
          timeout: const Duration(seconds: 1),
        );
      }
    } catch (_) {}

    await _txSub?.cancel();
    await _cmdSub?.cancel();
    await _connStateSub?.cancel();
    _txSub = null;
    _cmdSub = null;
    _connStateSub = null;
    _txParser.clear();
    _cmdParser.clear();
    _pendingCmdCompleter = null;
    _pendingCmdName = null;
    _txChar = null;
    _rxChar = null;
    _cmdChar = null;

    try {
      await _device?.disconnect();
    } catch (_) {}
    _device = null;

    if (!silent) {
      _emitStatus(ConnectionStatus.disconnected);
    }
  }

  void dispose() {
    disconnect(silent: true);
    _telemetryController.close();
    _connectionController.close();
  }
}
