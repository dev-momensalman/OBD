import 'dart:async';
import 'dart:convert';
import 'dart:developer' as dev;
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:obd_vision/core/constants/obd_constants.dart';
import 'package:obd_vision/core/errors/exceptions.dart';
import '../../domain/entities/ble_discovered_device.dart';
import '../../domain/entities/connection_status.dart';
import '../../domain/entities/dtc_fault.dart';
import '../../domain/entities/telemetry_snapshot.dart';
import '../models/dtc_fault_model.dart';
import '../models/measured_evidence_model.dart';
import '../models/telemetry_snapshot_model.dart';

export '../../domain/entities/ble_discovered_device.dart';

/// Incremental byte-level UTF-8 / newline-delimited JSON parser.
///
/// Buffers raw bytes so multi-byte UTF-8 characters split across 20-byte BLE
/// MTU notification packets decode losslessly, and processes every complete
/// newline-delimited frame before applying buffer overflow truncation.
class Esp32BleFrameParser {
  final List<int> _byteBuffer = <int>[];
  static const int _maxBufferLength = 8192;

  List<Map<String, dynamic>> feedBytes(List<int> bytes) {
    if (bytes.isEmpty) return const [];
    _byteBuffer.addAll(bytes);

    final decoded = <Map<String, dynamic>>[];
    var start = 0;
    var lastNewlineIndex = -1;

    for (var i = 0; i < _byteBuffer.length; i++) {
      if (_byteBuffer[i] == 0x0A) {
        // '\n'
        var end = i;
        if (end > start && _byteBuffer[end - 1] == 0x0D) {
          // Strip '\r' in CRLF frames
          end--;
        }
        final lineBytes = _byteBuffer.sublist(start, end);
        lastNewlineIndex = i;
        start = i + 1;

        if (lineBytes.length > _maxBufferLength) {
          dev.log(
            'Dropping oversized BLE JSON frame (${lineBytes.length} bytes)',
            name: 'Esp32BleFrameParser',
          );
          continue;
        }

        final line = utf8.decode(lineBytes, allowMalformed: true).trim();
        if (line.isEmpty) continue;

        try {
          final json = jsonDecode(line);
          if (json is Map<String, dynamic>) {
            decoded.add(json);
          } else if (json is Map) {
            decoded.add(Map<String, dynamic>.from(json));
          } else {
            dev.log(
              'Ignoring non-object BLE JSON payload: ${json.runtimeType}',
              name: 'Esp32BleFrameParser',
            );
          }
        } catch (e) {
          dev.log(
            'Skipping malformed BLE JSON frame: $e',
            name: 'Esp32BleFrameParser',
          );
        }
      }
    }

    if (lastNewlineIndex != -1) {
      _byteBuffer.removeRange(0, lastNewlineIndex + 1);
    }

    // Apply cap only to the remaining unterminated tail fragment so valid
    // complete frames in a multi-frame burst are never discarded.
    if (_byteBuffer.length > _maxBufferLength) {
      dev.log(
        'Clearing oversized unterminated BLE buffer tail (${_byteBuffer.length} bytes)',
        name: 'Esp32BleFrameParser',
      );
      _byteBuffer.clear();
    }

    return decoded;
  }

  List<Map<String, dynamic>> feedChunk(String chunk) {
    if (chunk.isEmpty) return const [];
    return feedBytes(utf8.encode(chunk));
  }

  void clear() => _byteBuffer.clear();
}

/// Pure static decoders mapping ESP32 `0000FFE0` JSON frames to data models
/// without fabricating synthetic sensor values when fields are missing.
class Esp32JsonProtocol {
  Esp32JsonProtocol._();

  static const Set<String> _telemetryFrameTypes = {'live_data', 'telemetry', 'status'};

  static const Map<String, (DtcSeverity, DtcUrgency)> _knownDtcCatalog = {
    // Immediate stop / safety critical faults
    'P0217': (DtcSeverity.critical, DtcUrgency.immediateStop),
    'P0218': (DtcSeverity.critical, DtcUrgency.immediateStop),
    'P0219': (DtcSeverity.critical, DtcUrgency.immediateStop),
    'P0300': (DtcSeverity.critical, DtcUrgency.immediateStop),
    'P0524': (DtcSeverity.critical, DtcUrgency.immediateStop),
    'P0562': (DtcSeverity.critical, DtcUrgency.serviceSoon),
    'U0100': (DtcSeverity.critical, DtcUrgency.immediateStop),
    'U0101': (DtcSeverity.critical, DtcUrgency.immediateStop),
    // Warning drivetrain, fuel, ignition & emission faults
    'P0101': (DtcSeverity.warning, DtcUrgency.serviceSoon),
    'P0113': (DtcSeverity.warning, DtcUrgency.serviceSoon),
    'P0128': (DtcSeverity.warning, DtcUrgency.routineInspection),
    'P0133': (DtcSeverity.warning, DtcUrgency.serviceSoon),
    'P0171': (DtcSeverity.warning, DtcUrgency.serviceSoon),
    'P0172': (DtcSeverity.warning, DtcUrgency.serviceSoon),
    'P0174': (DtcSeverity.warning, DtcUrgency.serviceSoon),
    'P0175': (DtcSeverity.warning, DtcUrgency.serviceSoon),
    'P0301': (DtcSeverity.warning, DtcUrgency.serviceSoon),
    'P0302': (DtcSeverity.warning, DtcUrgency.serviceSoon),
    'P0303': (DtcSeverity.warning, DtcUrgency.serviceSoon),
    'P0304': (DtcSeverity.warning, DtcUrgency.serviceSoon),
    'P0305': (DtcSeverity.warning, DtcUrgency.serviceSoon),
    'P0306': (DtcSeverity.warning, DtcUrgency.serviceSoon),
    'P0401': (DtcSeverity.warning, DtcUrgency.routineInspection),
    'P0420': (DtcSeverity.warning, DtcUrgency.routineInspection),
    'P0500': (DtcSeverity.warning, DtcUrgency.serviceSoon),
    'P0505': (DtcSeverity.warning, DtcUrgency.serviceSoon),
    // Minor / informational faults
    'P0442': (DtcSeverity.info, DtcUrgency.routineInspection),
    'P0456': (DtcSeverity.info, DtcUrgency.routineInspection),
  };

  /// Parses a telemetry JSON frame when valid numeric sensor readings exist.
  /// Returns `null` for non-telemetry control/ack/error frames or empty frames.
  static TelemetrySnapshotModel? tryParseTelemetryJson(
    Map<String, dynamic> json,
  ) {
    final type = json['type']?.toString().trim().toLowerCase();
    if (type != null && type.isNotEmpty && !_telemetryFrameTypes.contains(type)) {
      return null;
    }

    final rpm = _numOrNullable(json['rpm'] ?? json['engine_rpm']);
    final speed = _numOrNullable(json['speed'] ?? json['vehicle_speed']);
    final coolant = _numOrNullable(
      json['coolant_temp'] ?? json['ect'] ?? json['coolant'],
    );
    final voltage = _numOrNullable(json['battery_v'] ?? json['voltage']);
    final load = _numOrNullable(json['engine_load'] ?? json['load']);
    final stft = _numOrNullable(json['stft_b1'] ?? json['stft']);
    final ltft = _numOrNullable(json['ltft_b1'] ?? json['ltft']);
    final throttle = _numOrNullable(json['throttle'] ?? json['tps']);
    final mapKpa = _numOrNullable(json['map_kpa'] ?? json['map']);

    final hasAnyReading = rpm != null ||
        speed != null ||
        coolant != null ||
        voltage != null ||
        load != null ||
        stft != null ||
        ltft != null ||
        throttle != null ||
        mapKpa != null;

    if (!hasAnyReading) return null;

    final rawTs = json['timestamp'];
    final parsedTs = rawTs is String ? DateTime.tryParse(rawTs.trim()) : null;

    return TelemetrySnapshotModel(
      engineRpm: rpm,
      vehicleSpeedKmH: speed,
      coolantTempC: coolant,
      batteryVoltage: voltage,
      engineLoadPercent: load,
      shortTermFuelTrimPercent: stft,
      longTermFuelTrimPercent: ltft,
      throttlePositionPercent: throttle,
      mapKpa: mapKpa,
      timestamp: parsedTs ?? DateTime.now(),
      isTimestampVerified: true,
      source: TelemetrySource.physicalBle,
    );
  }

  /// Preserves direct caller ergonomics while leaving absent PIDs as `null`.
  static TelemetrySnapshotModel parseTelemetryJson(Map<String, dynamic> json) {
    return tryParseTelemetryJson(json) ??
        TelemetrySnapshotModel(
          timestamp: DateTime.now(),
          source: TelemetrySource.physicalBle,
        );
  }

  static List<DtcFaultModel> parseDtcsJson(Map<String, dynamic> json) {
    if (!json.containsKey('dtcs') && !json.containsKey('codes')) {
      throw const ObdProtocolException(
        'Missing dtcs/codes array in ESP32 DTC response',
      );
    }
    final raw = json['dtcs'] ?? json['codes'];
    if (raw is! List) {
      throw ObdProtocolException(
        'Invalid dtcs payload type (${raw.runtimeType}) in ESP32 response',
      );
    }

    final parsed = <DtcFaultModel>[];
    for (final entry in raw) {
      if (entry is String && entry.trim().isNotEmpty) {
        final code = entry.trim().toUpperCase();
        final (sev, urg) = _lookupDtcClassification(code);
        parsed.add(
          DtcFaultModel(
            code: code,
            system: _inferSystemFromCode(code),
            description: 'Stored ECU fault code $code',
            severity: sev,
            urgency: urg,
          ),
        );
      } else if (entry is Map) {
        final map = Map<String, dynamic>.from(entry);
        final code = (map['code'] ?? '').toString().trim().toUpperCase();
        if (code.isEmpty) continue;
        final (catalogSev, catalogUrg) = _lookupDtcClassification(code);
        final severityStr =
            (map['severity'] ?? '').toString().toLowerCase().trim();
        final severity = switch (severityStr) {
          'critical' || 'high' => DtcSeverity.critical,
          'warning' || 'medium' => DtcSeverity.warning,
          'info' || 'low' => DtcSeverity.info,
          _ => catalogSev,
        };
        final urgencyStr =
            (map['urgency'] ?? '').toString().toLowerCase().trim();
        final urgency = switch (urgencyStr) {
          'immediate' || 'immediate_stop' => DtcUrgency.immediateStop,
          'service_soon' || 'soon' => DtcUrgency.serviceSoon,
          'routine' || 'routine_inspection' => DtcUrgency.routineInspection,
          _ => catalogUrg,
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
            urgency: urgency,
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
    final rawTs = json['measured_at'] ?? json['timestamp'];
    final parsedTs = rawTs is String ? DateTime.tryParse(rawTs.trim()) : null;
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
      measuredAt: parsedTs ?? DateTime.now(),
      isTimestampVerified: true,
    );
  }

  static double? _numOrNullable(dynamic value) {
    if (value == null || value is bool) return null;
    if (value is num) {
      final d = value.toDouble();
      return d.isFinite ? d : null;
    }
    if (value is String) {
      final parsed = double.tryParse(value.trim());
      return (parsed != null && parsed.isFinite) ? parsed : null;
    }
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

  static (DtcSeverity, DtcUrgency) _lookupDtcClassification(String code) {
    return _knownDtcCatalog[code] ??
        (DtcSeverity.unknown, DtcUrgency.unknown);
  }
}

/// Serializes BLE command requests, enforces mandatory `cmd` + `req_id` + `ok: true`
/// validation per protocol contract, fails timed-out calls cleanly, and aborts on disconnect.
class BleCommandCoordinator {
  Future<void> _queueTail = Future<void>.value();
  Completer<Map<String, dynamic>>? _pendingCompleter;
  String? _pendingCmdName;
  int? _pendingReqId;
  int _nextReqId = 1;

  bool get hasPendingCommand =>
      _pendingCompleter != null && !_pendingCompleter!.isCompleted;

  Future<Map<String, dynamic>> send({
    required String cmd,
    Map<String, dynamic>? params,
    required Future<void> Function(List<int> bytes) writeBytes,
    Duration timeout = const Duration(seconds: 4),
  }) {
    final completer = Completer<Map<String, dynamic>>();
    _queueTail = _queueTail.catchError((_) {}).then((_) async {
      final reqId = _nextReqId++;
      final inFlight = Completer<Map<String, dynamic>>();
      _pendingCmdName = cmd;
      _pendingReqId = reqId;
      _pendingCompleter = inFlight;

      final payloadMap = <String, dynamic>{
        'cmd': cmd,
        'req_id': reqId,
        if (params != null) ...params,
      };
      final bytes = utf8.encode('${jsonEncode(payloadMap)}\n');

      try {
        await writeBytes(bytes);
        final response = await inFlight.future.timeout(
          timeout,
          onTimeout: () => throw BleCommandTimeoutException(cmd, timeout),
        );
        if (!completer.isCompleted) {
          completer.complete(response);
        }
      } catch (e, st) {
        if (!completer.isCompleted) {
          completer.completeError(e, st);
        }
      } finally {
        if (identical(_pendingCompleter, inFlight)) {
          _pendingCompleter = null;
          _pendingCmdName = null;
          _pendingReqId = null;
        }
      }
    });

    return completer.future;
  }

  /// Strictly validates `cmd`, `req_id`, and `ok == true` before resolving.
  /// Returns `true` when matched against the active command, `false` if ignored.
  bool handleIncomingFrame(Map<String, dynamic> frame) {
    final inFlight = _pendingCompleter;
    final expectedCmd = _pendingCmdName;
    final expectedReqId = _pendingReqId;
    if (inFlight == null ||
        inFlight.isCompleted ||
        expectedCmd == null ||
        expectedReqId == null) {
      return false;
    }

    final respCmd = frame['cmd'] is String ? (frame['cmd'] as String).trim() : null;
    if (respCmd == null || respCmd.isEmpty || respCmd != expectedCmd) {
      return false;
    }

    final respReqId = frame['req_id'];
    if (respReqId is! int || respReqId != expectedReqId) {
      return false;
    }

    final ok = frame['ok'];
    if (ok == false) {
      final msg = frame['error']?.toString() ??
          'ESP32 command "$expectedCmd" rejected by adapter';
      inFlight.completeError(ObdProtocolException(msg));
      return true;
    }
    if (ok != true) {
      inFlight.completeError(
        ObdProtocolException(
          'Missing or invalid ok acknowledgement for command "$expectedCmd"',
        ),
      );
      return true;
    }

    inFlight.complete(frame);
    return true;
  }

  void abortPending(Object error, [StackTrace? stackTrace]) {
    final inFlight = _pendingCompleter;
    if (inFlight != null && !inFlight.isCompleted) {
      inFlight.completeError(error, stackTrace);
    }
    _pendingCompleter = null;
    _pendingCmdName = null;
    _pendingReqId = null;
  }
}

/// Real ESP32 BLE OBD-II transport over GATT Service `0000FFE0`
/// (`FFE1` TX Notify, `FFE2` RX Write, `FFE3` CMD Write+Notify).
class BleObdDataSource {
  static const Duration defaultMaxTelemetryAge = Duration(seconds: 5);
  static const int defaultLiveIntervalMs = 100; // 10 Hz per PRD F-006

  final Duration maxTelemetryAge;
  final _telemetryController =
      StreamController<TelemetrySnapshotModel>.broadcast();
  final _connectionController =
      StreamController<ConnectionStatus>.broadcast();
  final _txParser = Esp32BleFrameParser();
  final _cmdParser = Esp32BleFrameParser();
  final _commandCoordinator = BleCommandCoordinator();

  ConnectionStatus _status = ConnectionStatus.disconnected;
  BluetoothDevice? _device;
  BluetoothCharacteristic? _txChar;
  BluetoothCharacteristic? _cmdChar;
  StreamSubscription<List<int>>? _txSub;
  StreamSubscription<List<int>>? _cmdSub;
  StreamSubscription<BluetoothConnectionState>? _connStateSub;

  String? _preferredRemoteId;
  TelemetrySnapshotModel? _latestTelemetry;
  Map<String, dynamic> _latestRawJson = const {};
  int _connectionGeneration = 0;
  int? _latestTelemetryGeneration;

  BleObdDataSource({this.maxTelemetryAge = defaultMaxTelemetryAge});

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

  void _invalidateTelemetryCache() {
    _latestTelemetry = null;
    _latestRawJson = const {};
    _latestTelemetryGeneration = null;
  }

  Future<List<BleDiscoveredDevice>> scanForAdapters({
    Duration timeout = const Duration(seconds: 5),
  }) async {
    final adapterState = await FlutterBluePlus.adapterState.first.timeout(
      const Duration(seconds: 3),
      onTimeout: () => BluetoothAdapterState.unknown,
    );
    if (adapterState != BluetoothAdapterState.on) {
      throw const ObdProtocolException('Bluetooth adapter is turned off or unavailable');
    }

    final found = <String, BleDiscoveredDevice>{};
    final sub = FlutterBluePlus.onScanResults.listen((results) {
      for (final r in results) {
        final name = r.device.platformName.isNotEmpty
            ? r.device.platformName
            : r.advertisementData.advName;
        final upperName = name.toUpperCase();
        final hasObdUuid = r.advertisementData.serviceUuids.any(
          (u) => u.str.toLowerCase().contains('ffe0'),
        );
        final matchesKnownAdapterName = upperName.contains('OBD') ||
            upperName.contains('ESP32') ||
            upperName.contains('ELM') ||
            upperName.contains('VEEPEAK') ||
            upperName.contains('VGATE') ||
            upperName.contains('KONNWEI');
        if (hasObdUuid || matchesKnownAdapterName) {
          found[r.device.remoteId.str] = BleDiscoveredDevice(
            id: r.device.remoteId.str,
            name: name.isNotEmpty ? name : r.device.remoteId.str,
            rssi: r.rssi,
            isVerifiedObdAdapter: hasObdUuid,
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
      ..sort((a, b) {
        if (a.isVerifiedObdAdapter != b.isVerifiedObdAdapter) {
          return a.isVerifiedObdAdapter ? -1 : 1;
        }
        return b.rssi.compareTo(a.rssi);
      });
    return list;
  }

  Future<void> connectToAdapter({String? remoteId}) async {
    final targetId = remoteId ?? _preferredRemoteId;
    _connectionGeneration++;
    _invalidateTelemetryCache();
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
          throw const ObdProtocolException(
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
          _connectionGeneration++;
          _invalidateTelemetryCache();
          _commandCoordinator.abortPending(const BleDisconnectedException());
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
        throw ObdProtocolException(
          'BLE service 0000FFE0 not exposed by ${device.remoteId.str}',
        );
      }

      for (final ch in obdService.characteristics) {
        final u = ch.uuid.str.toLowerCase();
        if (u == ObdConstants.esp32TxNotifyUuid || u.contains('ffe1')) {
          _txChar = ch;
        } else if (u == ObdConstants.esp32CmdUuid || u.contains('ffe3')) {
          _cmdChar = ch;
        }
      }

      if (_txChar == null || _cmdChar == null) {
        throw const ObdProtocolException(
          'ESP32 BLE service 0000FFE0 missing required FFE1 (TX Notify) or FFE3 (CMD Write+Notify) characteristic',
        );
      }

      await _txChar!.setNotifyValue(true);
      await _txSub?.cancel();
      _txSub = _txChar!.onValueReceived.listen(_handleTxBytes);

      await _cmdChar!.setNotifyValue(true);
      await _cmdSub?.cancel();
      _cmdSub = _cmdChar!.onValueReceived.listen(_handleCmdBytes);

      await sendCommand(ObdConstants.bleCmdConnect);
      await sendCommand(
        ObdConstants.bleCmdLiveStart,
        params: const {'interval_ms': defaultLiveIntervalMs},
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
      final snapshot = Esp32JsonProtocol.tryParseTelemetryJson(frame);
      if (snapshot == null) continue;
      _latestRawJson = frame;
      _latestTelemetry = snapshot;
      _latestTelemetryGeneration = _connectionGeneration;
      if (!_telemetryController.isClosed) {
        _telemetryController.add(snapshot);
      }
    }
  }

  void _handleCmdBytes(List<int> bytes) {
    final frames = _cmdParser.feedBytes(bytes);
    for (final frame in frames) {
      _commandCoordinator.handleIncomingFrame(frame);
    }
  }

  Future<Map<String, dynamic>> sendCommand(
    String cmd, {
    Map<String, dynamic>? params,
    Duration timeout = const Duration(seconds: 4),
  }) async {
    final cmdChar = _cmdChar;
    if (cmdChar == null) {
      throw const BleDisconnectedException(
        'ESP32 BLE command characteristic (FFE3) unavailable',
      );
    }

    return _commandCoordinator.send(
      cmd: cmd,
      params: params,
      timeout: timeout,
      writeBytes: (bytes) => cmdChar.write(bytes, withoutResponse: false),
    );
  }

  Future<List<DtcFaultModel>> fetchDtcs() async {
    final response = await sendCommand(ObdConstants.bleCmdReadDtcs);
    return Esp32JsonProtocol.parseDtcsJson(response);
  }

  bool _isLatestTelemetryFresh() {
    final latest = _latestTelemetry;
    if (latest == null) return false;
    if (!latest.isTimestampVerified) return false;
    if (_status != ConnectionStatus.connected) return false;
    if (_latestTelemetryGeneration != _connectionGeneration) return false;
    return DateTime.now().difference(latest.timestamp) <= maxTelemetryAge;
  }

  Future<MeasuredEvidenceModel> fetchMeasuredEvidence(
    List<String> detectedDtcs,
  ) async {
    if (_isLatestTelemetryFresh() && _latestRawJson.isNotEmpty) {
      return Esp32JsonProtocol.parseEvidenceJson(_latestRawJson, detectedDtcs);
    }
    if (_status != ConnectionStatus.connected) {
      throw const BleDisconnectedException(
        'Cannot query OBD evidence while BLE adapter is disconnected',
      );
    }

    final statusJson = await sendCommand(ObdConstants.bleCmdStatus);
    final parsed = Esp32JsonProtocol.parseEvidenceJson(statusJson, detectedDtcs);
    if (parsed.coolantTempC != null ||
        parsed.batteryVoltage != null ||
        parsed.engineRpm != null ||
        parsed.vehicleSpeedKmH != null ||
        parsed.engineLoadPercent != null) {
      return parsed;
    }

    if (_isLatestTelemetryFresh()) {
      final latest = _latestTelemetry!;
      return MeasuredEvidenceModel(
        detectedDtcs: detectedDtcs,
        coolantTempC: latest.coolantTempC,
        batteryVoltage: latest.batteryVoltage,
        engineRpm: latest.engineRpm,
        vehicleSpeedKmH: latest.vehicleSpeedKmH,
        engineLoadPercent: latest.engineLoadPercent,
        shortTermFuelTrimPercent: latest.shortTermFuelTrimPercent,
        longTermFuelTrimPercent: latest.longTermFuelTrimPercent,
        measuredAt: latest.timestamp,
      );
    }

    return MeasuredEvidenceModel(
      detectedDtcs: detectedDtcs,
      measuredAt: MeasuredEvidenceModel.unverifiedEpoch,
      isTimestampVerified: false,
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

    _connectionGeneration++;
    _invalidateTelemetryCache();
    _commandCoordinator.abortPending(const BleDisconnectedException());

    await _txSub?.cancel();
    await _cmdSub?.cancel();
    await _connStateSub?.cancel();
    _txSub = null;
    _cmdSub = null;
    _connStateSub = null;
    _txParser.clear();
    _cmdParser.clear();
    _txChar = null;
    _cmdChar = null;

    try {
      await _device?.disconnect();
    } catch (_) {}
    _device = null;

    if (!silent) {
      _emitStatus(ConnectionStatus.disconnected);
    }
  }

  Future<void> dispose() async {
    await disconnect(silent: true);
    if (!_telemetryController.isClosed) {
      await _telemetryController.close();
    }
    if (!_connectionController.isClosed) {
      await _connectionController.close();
    }
  }
}
