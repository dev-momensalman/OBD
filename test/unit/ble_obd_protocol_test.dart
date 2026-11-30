import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:obd_vision/core/errors/failures.dart';
import 'package:obd_vision/core/utils/pid_decoder.dart';
import 'package:obd_vision/features/diagnostics/data/datasources/ble_obd_datasource.dart';
import 'package:obd_vision/features/diagnostics/data/datasources/mock_obd_datasource.dart';
import 'package:obd_vision/features/diagnostics/data/repositories/obd_repository_impl.dart';
import 'package:obd_vision/features/diagnostics/domain/entities/dtc_fault.dart';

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

  group('Esp32BleFrameParser Fragmented JSON Frame Reassembly', () {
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
  });

  group('Esp32JsonProtocol Decoding', () {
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

    test('parses both map objects and string DTC lists from FFE3 responses', () {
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
        ],
      };

      final parsed = Esp32JsonProtocol.parseDtcsJson(objResponse);
      expect(parsed.length, 2);
      expect(parsed[0].code, 'P0303');
      expect(parsed[0].description, 'Cylinder 3 Misfire Detected');
      expect(parsed[1].code, 'P0217');
      expect(parsed[1].severity, DtcSeverity.critical);

      final stringList = Esp32JsonProtocol.parseDtcsJson({
        'dtcs': ['P0420'],
      });
      expect(stringList.single.code, 'P0420');
      expect(stringList.single.system, 'Emissions');
    });
  });

  group('ObdRepositoryImpl Dual-Mode BLE/Simulator Switching', () {
    test('returns BluetoothFailure and reverts to simulator if BLE connect fails', () async {
      final mockDs = MockObdDataSource();
      addTearDown(mockDs.dispose);
      final bleDs = _MockBleObdDataSource();
      when(() => bleDs.telemetryStream).thenAnswer((_) => const Stream.empty());
      when(() => bleDs.connectionStatusStream)
          .thenAnswer((_) => const Stream.empty());
      when(() => bleDs.disconnect(silent: any(named: 'silent')))
          .thenAnswer((_) async {});
      when(() => bleDs.connectToAdapter())
          .thenThrow(Exception('Bluetooth adapter is off'));

      final repo = ObdRepositoryImpl(
        mockDataSource: mockDs,
        bleDataSource: bleDs,
      );

      final result = await repo.toggleConnection(usePhysicalBle: true);
      expect(result.isError, isTrue);
      expect(result.errorOrNull, isA<BluetoothFailure>());
      expect(repo.isPhysicalBle, isFalse);

      final backToSim = await repo.toggleConnection(usePhysicalBle: false);
      expect(backToSim.isSuccess, isTrue);
    });
  });
}
