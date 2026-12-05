import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:obd_vision/core/errors/exceptions.dart';
import 'package:obd_vision/core/errors/failures.dart';
import 'package:obd_vision/core/utils/pid_decoder.dart';
import 'package:obd_vision/features/diagnostics/data/datasources/ble_obd_datasource.dart';
import 'package:obd_vision/features/diagnostics/data/datasources/mock_obd_datasource.dart';
import 'package:obd_vision/features/diagnostics/data/models/measured_evidence_model.dart';
import 'package:obd_vision/features/diagnostics/data/models/telemetry_snapshot_model.dart';
import 'package:obd_vision/features/diagnostics/data/repositories/obd_repository_impl.dart';
import 'package:obd_vision/features/diagnostics/domain/entities/dtc_fault.dart';
import 'package:obd_vision/features/diagnostics/domain/entities/telemetry_snapshot.dart';

class _MockBleObdDataSource extends Mock implements BleObdDataSource {}

void main() {
  group('Extended PidDecoder SAE J1979 Formulas', () {
    test('decodes fuel trim percentage (0x80 = 0%, 0xA0 = +25%)', () {
      expect(PidDecoder.decodeFuelTrim(128), closeTo(0.0, 0.001));
      expect(PidDecoder.decodeFuelTrim(160), closeTo(25.0, 0.001));
      expect(PidDecoder.decodeFuelTrim(96), closeTo(-25.0, 0.001));
    });

    test('decodes throttle position, MAF, IAT, MAP, and timing advance', () {
      expect(PidDecoder.decodeThrottlePosition(255), closeTo(100.0, 0.001));
      expect(PidDecoder.decodeMaf(0x04, 0xE2), closeTo(12.5, 0.001));
      expect(PidDecoder.decodeIntakeAirTemp(75), closeTo(35.0, 0.001));
      expect(PidDecoder.decodeMapKpa(48), closeTo(48.0, 0.001));
      expect(PidDecoder.decodeTimingAdvance(158), closeTo(15.0, 0.001));
    });
  });

  group('Esp32BleFrameParser Edge & Safety Cases', () {
    test('reassembles split MTU chunks ending in newline and drops invalid lines', () {
      final parser = Esp32BleFrameParser();

      expect(parser.feedChunk('{"type":"live_data","rpm":'), isEmpty);
      final parsed = parser.feedChunk(
        '2150,"speed":65}\nBAD_NOISE_LINE\n{"cmd":"read_dtcs","dtcs":["P0301"]}\n{"partial":',
      );

      expect(parsed.length, 2);
      expect(parsed[0]['rpm'], 2150);
      expect(parsed[0]['speed'], 65);
      expect(parsed[1]['cmd'], 'read_dtcs');

      final tail = parser.feedChunk('true}\n');
      expect(tail.length, 1);
      expect(tail.first['partial'], isTrue);
    });

    test('decodes multi-byte UTF-8 Arabic characters split across BLE packets losslessly', () {
      final parser = Esp32BleFrameParser();
      final bytes = utf8.encode('{"msg":"تقطيع في الأسطوانة"}\n');
      // Split right inside multi-byte Arabic codepoint
      final chunk1 = bytes.sublist(0, 12);
      final chunk2 = bytes.sublist(12);

      expect(parser.feedBytes(chunk1), isEmpty);
      final decoded = parser.feedBytes(chunk2);
      expect(decoded.single['msg'], 'تقطيع في الأسطوانة');
    });

    test('preserves complete valid frames in overflow chunk and drops non-map primitives', () {
      final parser = Esp32BleFrameParser();
      final bigTail = 'x' * 9000;
      final frames = parser.feedChunk(
        '42\r\n["arr"]\r\n{"rpm":1800}\r\n{bad_json}\r\n{"rpm":1950}\r\n$bigTail',
      );

      expect(frames.length, 2);
      expect(frames[0]['rpm'], 1800);
      expect(frames[1]['rpm'], 1950);

      // Recovery after overflow tail truncation
      final recovered = parser.feedChunk('{"rpm":900}\n');
      expect(recovered.single['rpm'], 900);
    });
  });

  group('Esp32JsonProtocol & Model Null Safety', () {
    test('leaves missing sensors as null instead of synthetic defaults', () {
      final partial = Esp32JsonProtocol.parseTelemetryJson(const {'rpm': 1420});
      expect(partial.engineRpm, 1420.0);
      expect(partial.vehicleSpeedKmH, isNull);
      expect(partial.coolantTempC, isNull);
      expect(partial.batteryVoltage, isNull);
      expect(partial.engineLoadPercent, isNull);
      expect(partial.source, TelemetrySource.physicalBle);
    });

    test('tryParseTelemetryJson rejects non-telemetry control frames', () {
      expect(
        Esp32JsonProtocol.tryParseTelemetryJson(const {'type': 'ack', 'ok': true}),
        isNull,
      );
      expect(
        Esp32JsonProtocol.tryParseTelemetryJson(const <String, dynamic>{}),
        isNull,
      );
    });

    test('parses ESP32 live_data JSON telemetry and MeasuredEvidence', () {
      final json = <String, dynamic>{
        'type': 'live_data',
        'rpm': 2300,
        'speed': 72,
        'coolant_temp': 95.5,
        'battery_v': 14.2,
        'engine_load': 44.0,
        'stft_b1': 3.2,
        'ltft_b1': 6.4,
      };

      final snap = Esp32JsonProtocol.parseTelemetryJson(json);
      expect(snap.engineRpm, 2300.0);
      expect(snap.vehicleSpeedKmH, 72.0);
      expect(snap.coolantTempC, 95.5);
      expect(snap.batteryVoltage, 14.2);

      final evidence = Esp32JsonProtocol.parseEvidenceJson(json, const ['P0171']);
      expect(evidence.shortTermFuelTrimPercent, 3.2);
      expect(evidence.longTermFuelTrimPercent, 6.4);
      expect(evidence.detectedDtcs, const ['P0171']);
    });

    test('parses DTCs and throws ObdProtocolException when dtcs array is missing or invalid', () {
      expect(
        () => Esp32JsonProtocol.parseDtcsJson(const {'cmd': 'read_dtcs'}),
        throwsA(isA<ObdProtocolException>()),
      );
      expect(
        () => Esp32JsonProtocol.parseDtcsJson(const {'dtcs': 'bad_type'}),
        throwsA(isA<ObdProtocolException>()),
      );
      expect(
        Esp32JsonProtocol.parseDtcsJson(const {'dtcs': <String>[]}),
        isEmpty,
      );

      final objResponse = <String, dynamic>{
        'cmd': 'read_dtcs',
        'dtcs': [
          {
            'code': 'P0303',
            'status': 'stored',
            'description': 'Cylinder 3 Misfire Detected',
          },
          {
            'code': 'P0217',
            'severity': 'critical',
          },
          'P2999',
        ],
      };

      final parsed = Esp32JsonProtocol.parseDtcsJson(objResponse);
      expect(parsed.length, 3);
      expect(parsed[0].severity, DtcSeverity.warning);
      expect(parsed[0].urgency, DtcUrgency.serviceSoon);
      expect(parsed[1].severity, DtcSeverity.critical);
      expect(parsed[1].urgency, DtcUrgency.immediateStop);
      expect(parsed[2].severity, DtcSeverity.unknown);
      expect(parsed[2].urgency, DtcUrgency.unknown);
    });

    test('MeasuredEvidenceModel and TelemetrySnapshotModel reject fake DateTime.now on invalid/missing timestamps', () {
      final ev = MeasuredEvidenceModel.fromJson({
        'detectedDtcs': ['P0301', null],
        'coolantTempC': null,
        'batteryVoltage': '13.9',
        'engineRpm': 'bad',
        'measuredAt': 'invalid-date',
      });
      expect(ev.detectedDtcs, const ['P0301']);
      expect(ev.coolantTempC, isNull);
      expect(ev.batteryVoltage, 13.9);
      expect(ev.engineRpm, isNull);
      expect(ev.isTimestampVerified, isFalse);
      expect(ev.measuredAt.year, 1970);

      final ts = TelemetrySnapshotModel.fromJson({
        'engineRpm': null,
        'coolantTempC': double.nan,
      });
      expect(ts.engineRpm, isNull);
      expect(ts.coolantTempC, isNull);
      expect(ts.isTimestampVerified, isFalse);
      expect(ts.timestamp.year, 1970);
    });
  });

  group('BleCommandCoordinator Serialization, Timeouts & Disconnect Safety', () {
    test('throws BleCommandTimeoutException instead of returning fake ok:true', () async {
      final coordinator = BleCommandCoordinator();

      await expectLater(
        coordinator.send(
          cmd: 'read_dtcs',
          timeout: const Duration(milliseconds: 25),
          writeBytes: (_) async {},
        ),
        throwsA(isA<BleCommandTimeoutException>()),
      );
      expect(coordinator.hasPendingCommand, isFalse);
    });

    test('enforces mandatory cmd, req_id, and ok:true matching', () async {
      final coordinator = BleCommandCoordinator();

      final future = coordinator.send(
        cmd: 'read_dtcs',
        timeout: const Duration(seconds: 2),
        writeBytes: (_) async {
          scheduleMicrotask(() {
            expect(coordinator.handleIncomingFrame({'ok': true}), isFalse);
            expect(
              coordinator.handleIncomingFrame({'cmd': 'status', 'req_id': 1, 'ok': true}),
              isFalse,
            );
            // Reject missing req_id even if cmd & ok match
            expect(
              coordinator.handleIncomingFrame({'cmd': 'read_dtcs', 'ok': true}),
              isFalse,
            );
            expect(
              coordinator.handleIncomingFrame({
                'cmd': 'read_dtcs',
                'req_id': 999,
                'ok': true,
                'dtcs': <String>[],
              }),
              isFalse,
            );
            expect(
              coordinator.handleIncomingFrame({
                'cmd': 'read_dtcs',
                'req_id': 1,
                'ok': true,
                'dtcs': ['P0301'],
              }),
              isTrue,
            );
          });
        },
      );

      final resp = await future;
      expect(resp['dtcs'], const ['P0301']);
    });

    test('fails with ObdProtocolException when response omits ok:true', () async {
      final coordinator = BleCommandCoordinator();

      final future = coordinator.send(
        cmd: 'status',
        timeout: const Duration(seconds: 2),
        writeBytes: (_) async {
          scheduleMicrotask(() {
            expect(
              coordinator.handleIncomingFrame({'cmd': 'status', 'req_id': 1}),
              isTrue,
            );
          });
        },
      );

      await expectLater(future, throwsA(isA<ObdProtocolException>()));
    });

    test('serializes concurrent commands in strict FIFO order without clobbering', () async {
      final coordinator = BleCommandCoordinator();
      final writeOrder = <String>[];

      final f1 = coordinator.send(
        cmd: 'status',
        writeBytes: (bytes) async {
          final map = jsonDecode(utf8.decode(bytes).trim()) as Map<String, dynamic>;
          writeOrder.add(map['cmd'] as String);
          Timer(const Duration(milliseconds: 20), () {
            coordinator.handleIncomingFrame({
              'cmd': 'status',
              'req_id': map['req_id'],
              'ok': true,
            });
          });
        },
      );

      final f2 = coordinator.send(
        cmd: 'read_dtcs',
        writeBytes: (bytes) async {
          final map = jsonDecode(utf8.decode(bytes).trim()) as Map<String, dynamic>;
          writeOrder.add(map['cmd'] as String);
          scheduleMicrotask(() {
            coordinator.handleIncomingFrame({
              'cmd': 'read_dtcs',
              'req_id': map['req_id'],
              'ok': true,
              'dtcs': <String>[],
            });
          });
        },
      );

      final results = await Future.wait([f1, f2]);
      expect(writeOrder, const ['status', 'read_dtcs']);
      expect(results[0]['cmd'], 'status');
      expect(results[1]['cmd'], 'read_dtcs');
    });

    test('aborts pending command with BleDisconnectedException on disconnect', () async {
      final coordinator = BleCommandCoordinator();
      final pending = coordinator.send(
        cmd: 'diagnose',
        timeout: const Duration(seconds: 5),
        writeBytes: (_) async {
          scheduleMicrotask(() {
            coordinator.abortPending(const BleDisconnectedException());
          });
        },
      );

      await expectLater(pending, throwsA(isA<BleDisconnectedException>()));
    });
  });

  group('ObdRepositoryImpl Dual-Mode BLE/Simulator Switching & Timeout Mapping', () {
    test('returns BluetoothFailure and reverts to simulator if BLE connect fails', () async {
      final mockDs = MockObdDataSource();
      addTearDown(mockDs.dispose);
      final bleDs = _MockBleObdDataSource();
      when(() => bleDs.telemetryStream).thenAnswer((_) => const Stream.empty());
      when(() => bleDs.connectionStatusStream)
          .thenAnswer((_) => const Stream.empty());
      when(() => bleDs.disconnect(silent: any(named: 'silent')))
          .thenAnswer((_) async {});
      when(() => bleDs.dispose()).thenAnswer((_) async {});
      when(() => bleDs.connectToAdapter())
          .thenThrow(Exception('Bluetooth adapter is off'));

      final repo = ObdRepositoryImpl(
        mockDataSource: mockDs,
        bleDataSource: bleDs,
      );
      addTearDown(repo.dispose);

      final result = await repo.toggleConnection(usePhysicalBle: true);
      expect(result.isError, isTrue);
      expect(result.errorOrNull, isA<BluetoothFailure>());
      expect(repo.isPhysicalBle, isFalse);

      final backToSim = await repo.toggleConnection(usePhysicalBle: false);
      expect(backToSim.isSuccess, isTrue);
    });

    test('maps BleCommandTimeoutException to ObdTimeoutFailure', () async {
      final mockDs = MockObdDataSource();
      final bleDs = _MockBleObdDataSource();
      when(() => bleDs.telemetryStream).thenAnswer((_) => const Stream.empty());
      when(() => bleDs.connectionStatusStream)
          .thenAnswer((_) => const Stream.empty());
      when(() => bleDs.connectToAdapter()).thenAnswer((_) async {});
      when(() => bleDs.fetchDtcs()).thenThrow(
        const BleCommandTimeoutException('read_dtcs', Duration(seconds: 4)),
      );
      when(() => bleDs.dispose()).thenAnswer((_) async {});

      final repo = ObdRepositoryImpl(
        mockDataSource: mockDs,
        bleDataSource: bleDs,
      );
      addTearDown(repo.dispose);

      await repo.toggleConnection(usePhysicalBle: true);
      final scan = await repo.scanActiveFaultCodes();
      expect(scan.isError, isTrue);
      expect(scan.errorOrNull, isA<ObdTimeoutFailure>());
    });
  });
}
