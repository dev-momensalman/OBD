import '../entities/ai_analyze_response.dart';
import '../entities/ai_scenario.dart';
import '../entities/dtc_fault.dart';
import '../entities/measured_evidence.dart';
import '../entities/telemetry_snapshot.dart';

/// Domain boundary for remote AI diagnostic analysis.
abstract class IAiDiagnosticGateway {
  Future<AiHealthStatus> checkHealth();

  Future<List<AiScenario>> getScenarios();

  Future<AiAnalyzeResponse> analyze({
    Map<String, dynamic>? vehicle,
    required List<DtcFault> dtcs,
    required MeasuredEvidence evidence,
    List<TelemetrySnapshot> recentSamples = const [],
    required String lang,
  });
}
