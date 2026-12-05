import 'package:flutter_test/flutter_test.dart';
import 'package:obd_vision/core/errors/failures.dart';
import 'package:obd_vision/core/utils/result.dart';
import 'package:obd_vision/features/diagnostics/data/datasources/mock_obd_datasource.dart';
import 'package:obd_vision/features/diagnostics/data/repositories/obd_repository_impl.dart';
import 'package:obd_vision/features/diagnostics/domain/entities/ai_scenario.dart';
import 'package:obd_vision/features/diagnostics/domain/entities/ble_discovered_device.dart';
import 'package:obd_vision/features/diagnostics/domain/entities/connection_status.dart';
import 'package:obd_vision/features/diagnostics/domain/entities/dtc_fault.dart';
import 'package:obd_vision/features/diagnostics/domain/entities/measured_evidence.dart';
import 'package:obd_vision/features/diagnostics/domain/entities/telemetry_snapshot.dart';
import 'package:obd_vision/features/diagnostics/domain/repositories/i_obd_repository.dart';
import 'package:obd_vision/features/diagnostics/domain/services/rule_engine.dart';
import 'package:obd_vision/features/diagnostics/domain/usecases/run_diagnostic_scan_usecase.dart';

class _OverheatObdRepository implements IObdRepository {
  @override
  Stream<ConnectionStatus> get connectionStatusStream => const Stream.empty();

  @override
  Stream<TelemetrySnapshot> streamLiveTelemetry() => const Stream.empty();

  @override
  Future<Result<List<DtcFault>, Failure>> scanActiveFaultCodes() async =>
      const Success([]);

  @override
  Future<Result<MeasuredEvidence, Failure>> getMeasuredEvidence(
    List<String> detectedDtcs,
  ) async =>
      Success(
        MeasuredEvidence(
          detectedDtcs: const [],
          coolantTempC: 118.0,
          batteryVoltage: 14.0,
          engineRpm: 2500,
          measuredAt: DateTime(2026, 11, 27),
        ),
      );

  @override
  Future<Result<void, Failure>> toggleConnection({
    required bool usePhysicalBle,
  }) async =>
      const Success(null);

  @override
  Future<Result<List<BleDiscoveredDevice>, Failure>> scanForBleAdapters() async =>
      const Success([]);

  @override
  void setPreferredBleDeviceId(String deviceId) {}

  @override
  String get activeSimulationScenarioKey => AiScenario.defaultKey;

  @override
  List<AiScenario> get availableSimulationScenarios => const [];

  @override
  void setSimulationScenario(String key) {}

  @override
  Future<void> dispose() async {}
}

class _InsufficientEvidenceObdRepository implements IObdRepository {
  @override
  Stream<ConnectionStatus> get connectionStatusStream => const Stream.empty();

  @override
  Stream<TelemetrySnapshot> streamLiveTelemetry() => const Stream.empty();

  @override
  Future<Result<List<DtcFault>, Failure>> scanActiveFaultCodes() async =>
      const Success([]);

  @override
  Future<Result<MeasuredEvidence, Failure>> getMeasuredEvidence(
    List<String> detectedDtcs,
  ) async =>
      Success(
        MeasuredEvidence(
          detectedDtcs: const [],
          measuredAt: DateTime.now(),
        ),
      );

  @override
  Future<Result<void, Failure>> toggleConnection({
    required bool usePhysicalBle,
  }) async =>
      const Success(null);

  @override
  Future<Result<List<BleDiscoveredDevice>, Failure>> scanForBleAdapters() async =>
      const Success([]);

  @override
  void setPreferredBleDeviceId(String deviceId) {}

  @override
  String get activeSimulationScenarioKey => AiScenario.defaultKey;

  @override
  List<AiScenario> get availableSimulationScenarios => const [];

  @override
  void setSimulationScenario(String key) {}

  @override
  Future<void> dispose() async {}
}

void main() {
  group('RunDiagnosticScanUseCase Business Orchestration', () {
    late MockObdDataSource mockDataSource;
    late ObdRepositoryImpl repository;
    late RunDiagnosticScanUseCase useCase;

    setUp(() {
      mockDataSource = MockObdDataSource();
      repository = ObdRepositoryImpl(mockDataSource: mockDataSource);
      useCase = RunDiagnosticScanUseCase(
        repository: repository,
        ruleEngine: const RuleEngine(),
      );
    });

    tearDown(() {
      mockDataSource.dispose();
    });

    test(
      'orchestrates DTCs and RuleEngine offline without fabricating root causes',
      () async {
        final result = await useCase();

        expect(result.isSuccess, isTrue);
        final report = result.dataOrNull;
        expect(report, isNotNull);
        expect(report!.dtcs.length, 2);
        expect(report.overallSeverity, DtcSeverity.warning);
        expect(report.vehicleHealthScore, 82);
        expect(report.isAiAvailable, isFalse);
        expect(report.rankedCauses, isEmpty);
        expect(report.diagnosisSource, contains('Offline ECU Scan'));
        expect(
          report.plainLanguageExplanation,
          contains('unavailable offline'),
        );
        expect(report.safetyDisclaimer.isNotEmpty, isTrue);
      },
    );

    test('returns Err when repository fails to retrieve DTC codes', () async {
      mockDataSource.setShouldFailNextScan(true);

      final result = await useCase();
      expect(result.isError, isTrue);
      expect(result.errorOrNull?.message, contains('BUS BUSY'));
    });

    test(
      'generates urgent critical guidance when critical telemetry violation occurs offline without DTCs',
      () async {
        final overheatUseCase = RunDiagnosticScanUseCase(
          repository: _OverheatObdRepository(),
          ruleEngine: const RuleEngine(),
        );

        final result = await overheatUseCase();
        expect(result.isSuccess, isTrue);
        final report = result.dataOrNull!;
        expect(report.overallSeverity, DtcSeverity.critical);
        expect(report.vehicleHealthScore, 55);
        expect(report.isAiAvailable, isFalse);
        expect(report.confidenceScore, isNull);
        expect(report.minCostUsd, isNull);
        expect(report.maxCostUsd, isNull);
        expect(report.rankedCauses, isEmpty);
        expect(report.safetyWarning, isNotNull);
        expect(report.plainLanguageExplanation, isNot(contains('nominal')));
        expect(
          report.recommendedNextAction,
          isNot(contains('Continue normal driving')),
        );
      },
    );

    test(
      'returns unknown severity and null score when sensors and DTCs are missing',
      () async {
        final blindUseCase = RunDiagnosticScanUseCase(
          repository: _InsufficientEvidenceObdRepository(),
          ruleEngine: const RuleEngine(),
        );

        final result = await blindUseCase();
        expect(result.isSuccess, isTrue);
        final report = result.dataOrNull!;
        expect(report.hasSufficientEvidence, isFalse);
        expect(report.overallSeverity, DtcSeverity.unknown);
        expect(report.vehicleHealthScore, isNull);
        expect(report.confidenceScore, isNull);
      },
    );

    test(
      'merges fresh live TelemetrySnapshot and ignores stale snapshot',
      () async {
        final live = TelemetrySnapshot(
          engineRpm: 3450,
          vehicleSpeedKmH: 92,
          coolantTempC: 109,
          batteryVoltage: 13.5,
          engineLoadPercent: 62,
          timestamp: DateTime.now(),
        );

        final result = await useCase(liveSnapshot: live);
        expect(result.isSuccess, isTrue);
        final report = result.dataOrNull!;
        expect(report.measuredEvidence.engineRpm, 3450);
        expect(report.measuredEvidence.vehicleSpeedKmH, 92);
        expect(report.measuredEvidence.coolantTempC, 109);

        final stale = TelemetrySnapshot(
          engineRpm: 9999,
          coolantTempC: 140,
          timestamp: DateTime(2020, 1, 1),
        );
        final staleResult = await useCase(liveSnapshot: stale);
        expect(staleResult.dataOrNull!.measuredEvidence.engineRpm, isNot(9999));
      },
    );
    test(
      'retains detected DTCs while withholding Health Score when sensor evidence is insufficient',
      () async {
        final sparseRepo = _SparseTelemetryWithDtcRepository();
        final sparseUseCase = RunDiagnosticScanUseCase(
          repository: sparseRepo,
          ruleEngine: const RuleEngine(),
        );

        final result = await sparseUseCase();
        expect(result.isSuccess, isTrue);
        final report = result.dataOrNull!;
        expect(report.dtcs.length, 1);
        expect(report.overallSeverity, DtcSeverity.warning);
        expect(report.hasSufficientEvidence, isFalse);
        expect(report.vehicleHealthScore, isNull);
        expect(report.confidenceScore, isNull);
        expect(report.safetyWarning, contains('insufficient'));
        expect(report.modelLimitations, contains('0/5 core telemetry sensors'));
      },
    );
  });
}

class _SparseTelemetryWithDtcRepository implements IObdRepository {
  @override
  Stream<ConnectionStatus> get connectionStatusStream => const Stream.empty();

  @override
  Stream<TelemetrySnapshot> streamLiveTelemetry() => const Stream.empty();

  @override
  Future<Result<List<DtcFault>, Failure>> scanActiveFaultCodes() async =>
      const Success([
        DtcFault(
          code: 'P0301',
          system: 'Powertrain',
          description: 'Cylinder 1 Misfire Detected',
          severity: DtcSeverity.warning,
        ),
      ]);

  @override
  Future<Result<MeasuredEvidence, Failure>> getMeasuredEvidence(
    List<String> detectedDtcs,
  ) async =>
      Success(
        MeasuredEvidence(
          detectedDtcs: detectedDtcs,
          measuredAt: DateTime.now(),
        ),
      );

  @override
  Future<Result<void, Failure>> toggleConnection({
    required bool usePhysicalBle,
  }) async =>
      const Success(null);

  @override
  Future<Result<List<BleDiscoveredDevice>, Failure>> scanForBleAdapters() async =>
      const Success([]);

  @override
  void setPreferredBleDeviceId(String deviceId) {}

  @override
  String get activeSimulationScenarioKey => AiScenario.defaultKey;

  @override
  List<AiScenario> get availableSimulationScenarios => const [];

  @override
  void setSimulationScenario(String key) {}

  @override
  Future<void> dispose() async {}
}
