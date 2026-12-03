import 'dart:developer' as dev;

import 'package:obd_vision/core/errors/failures.dart';
import 'package:obd_vision/core/utils/result.dart';
import '../entities/ai_analyze_response.dart';
import '../entities/diagnostic_report.dart';
import '../entities/dtc_fault.dart';
import '../entities/measured_evidence.dart';
import '../entities/ranked_cause.dart';
import '../entities/telemetry_snapshot.dart';
import '../repositories/i_ai_diagnostic_gateway.dart';
import '../repositories/i_obd_repository.dart';
import '../services/rule_engine.dart';

/// Orchestrates vehicle fault scan, deterministic [RuleEngine] checks,
/// evidence completeness gating, optional remote AI enrichment, and safety metadata.
class RunDiagnosticScanUseCase {
  static const Duration maxLiveTelemetryStaleness = Duration(seconds: 10);

  final IObdRepository _repository;
  final RuleEngine _ruleEngine;
  final IAiDiagnosticGateway? _aiGateway;
  final bool Function() _isArabic;
  final Map<String, dynamic>? Function() _vehicleContextProvider;

  const RunDiagnosticScanUseCase({
    required IObdRepository repository,
    RuleEngine ruleEngine = const RuleEngine(),
    IAiDiagnosticGateway? aiGateway,
    bool Function()? isArabic,
    Map<String, dynamic>? Function()? vehicleContextProvider,
  })  : _repository = repository,
        _ruleEngine = ruleEngine,
        _aiGateway = aiGateway,
        _isArabic = isArabic ?? _defaultIsArabic,
        _vehicleContextProvider =
            vehicleContextProvider ?? _defaultVehicleContext;

  static bool _defaultIsArabic() => false;

  static Map<String, dynamic>? _defaultVehicleContext() => null;

  Future<Result<DiagnosticReport, Failure>> call({
    TelemetrySnapshot? liveSnapshot,
    List<TelemetrySnapshot> recentSamples = const [],
  }) async {
    final faultsResult = await _repository.scanActiveFaultCodes();
    if (faultsResult case Err(error: final err)) {
      return Err(err);
    }
    final rawDtcs = (faultsResult as Success<List<DtcFault>, Failure>).data;

    final arabic = _isArabic();
    final dtcs = arabic ? _localizeKnownDtcsArabic(rawDtcs) : rawDtcs;

    final dtcCodes = dtcs.map((d) => d.code).toList();
    final evidenceResult = await _repository.getMeasuredEvidence(dtcCodes);
    if (evidenceResult case Err(error: final err)) {
      return Err(err);
    }
    final baseEvidence =
        (evidenceResult as Success<MeasuredEvidence, Failure>).data;
    final evidence = _mergeLiveTelemetry(baseEvidence, liveSnapshot);

    final ruleViolations = _ruleEngine.evaluate(evidence, isArabic: arabic);
    final hasCriticalRule =
        ruleViolations.any((v) => v.severity == DtcSeverity.critical);
    final hasWarningRule =
        ruleViolations.any((v) => v.severity == DtcSeverity.warning);
    final hasCriticalDtc =
        dtcs.any((d) => d.severity == DtcSeverity.critical);
    final hasSufficientEvidence = RuleEngine.hasSufficientEvidence(evidence);
    final isInsufficientWithoutFaults =
        dtcs.isEmpty && ruleViolations.isEmpty && !hasSufficientEvidence;

    var overallSeverity = (hasCriticalRule || hasCriticalDtc)
        ? DtcSeverity.critical
        : (hasWarningRule || dtcs.isNotEmpty)
            ? DtcSeverity.warning
            : (isInsufficientWithoutFaults
                ? DtcSeverity.unknown
                : DtcSeverity.healthy);

    final healthScore = _ruleEngine.computeEvidenceBasedHealthScore(
      evidence: evidence,
      dtcs: dtcs,
      violations: ruleViolations,
    );

    final freshSamples = _filterFreshSamples(recentSamples, evidence.measuredAt);
    final aiResult = isInsufficientWithoutFaults
        ? null
        : await _tryAnalyzeRemotely(
            dtcs: dtcs,
            evidence: evidence,
            recentSamples: freshSamples,
            arabic: arabic,
          );
    if (aiResult?.severityOverride == DtcSeverity.critical) {
      overallSeverity = DtcSeverity.critical;
    }

    final isAiAvailable = aiResult != null;
    final rankedCauses = isAiAvailable
        ? aiResult.rankedCauses
        : const <RankedCause>[];

    final explanation = isInsufficientWithoutFaults
        ? _insufficientEvidenceExplanation(arabic: arabic)
        : ((aiResult != null && aiResult.summary.isNotEmpty)
            ? aiResult.summary
            : _offlineExplanation(
                dtcs: dtcs,
                violations: ruleViolations,
                arabic: arabic,
              ));

    final nextSteps = isInsufficientWithoutFaults
        ? _insufficientEvidenceNextSteps(arabic: arabic)
        : ((aiResult != null && aiResult.nextSteps.isNotEmpty)
            ? aiResult.nextSteps
            : _offlineNextSteps(
                dtcs: dtcs,
                violations: ruleViolations,
                arabic: arabic,
              ));

    final diagnosisSource = isInsufficientWithoutFaults
        ? (arabic
            ? 'بيانات الحساسات غير كافية — يلزم إعادة القراءة'
            : 'Insufficient Telemetry Evidence — Re-scan Required')
        : (aiResult != null
            ? (arabic
                ? 'ذكاء اصطناعي هجين (${aiResult.provider}) + محرك القواعد'
                : 'Hybrid AI (${aiResult.provider}) + RuleEngine')
            : (arabic
                ? 'فحص محلي بدون إنترنت (أكواد ECU + محرك القواعد)'
                : 'Offline ECU Scan (DTCs + RuleEngine Only)'));

    return Success(DiagnosticReport(
      id: 'rpt_${DateTime.now().millisecondsSinceEpoch}',
      timestamp: DateTime.now(),
      dtcs: dtcs,
      measuredEvidence: evidence,
      overallSeverity: overallSeverity,
      vehicleHealthScore: healthScore,
      plainLanguageExplanation: explanation,
      rankedCauses: rankedCauses,
      recommendedNextAction: nextSteps.first,
      nextSteps: nextSteps,
      safetyWarning: aiResult?.safetyWarning ??
          (ruleViolations.isNotEmpty ? ruleViolations.first.description : null),
      modelLimitations: aiResult?.limitations,
      diagnosisSource: diagnosisSource,
      isAiAvailable: isAiAvailable,
      hasSufficientEvidence: !isInsufficientWithoutFaults,
      confidenceScore: aiResult?.confidenceScore,
      minCostUsd: aiResult?.minCostUsd,
      maxCostUsd: aiResult?.maxCostUsd,
    ));
  }

  static List<TelemetrySnapshot> _filterFreshSamples(
    List<TelemetrySnapshot> samples,
    DateTime referenceTime,
  ) {
    if (samples.isEmpty) return const [];
    return samples
        .where(
          (s) =>
              referenceTime.difference(s.timestamp) <=
              const Duration(minutes: 2),
        )
        .toList(growable: false);
  }

  static MeasuredEvidence _mergeLiveTelemetry(
    MeasuredEvidence base,
    TelemetrySnapshot? live,
  ) {
    if (live == null) return base;
    if (base.measuredAt.difference(live.timestamp) > maxLiveTelemetryStaleness) {
      return base;
    }
    return MeasuredEvidence(
      detectedDtcs: base.detectedDtcs,
      coolantTempC: live.coolantTempC ?? base.coolantTempC,
      batteryVoltage: live.batteryVoltage ?? base.batteryVoltage,
      engineRpm: live.engineRpm ?? base.engineRpm,
      vehicleSpeedKmH: live.vehicleSpeedKmH ?? base.vehicleSpeedKmH,
      engineLoadPercent: live.engineLoadPercent ?? base.engineLoadPercent,
      shortTermFuelTrimPercent:
          live.shortTermFuelTrimPercent ?? base.shortTermFuelTrimPercent,
      longTermFuelTrimPercent:
          live.longTermFuelTrimPercent ?? base.longTermFuelTrimPercent,
      measuredAt: live.timestamp.isAfter(base.measuredAt)
          ? live.timestamp
          : base.measuredAt,
    );
  }

  Future<AiAnalyzeResponse?> _tryAnalyzeRemotely({
    required List<DtcFault> dtcs,
    required MeasuredEvidence evidence,
    required List<TelemetrySnapshot> recentSamples,
    required bool arabic,
  }) async {
    final gateway = _aiGateway;
    if (gateway == null) return null;
    try {
      return await gateway.analyze(
        vehicle: _vehicleContextProvider(),
        dtcs: dtcs,
        evidence: evidence,
        recentSamples: recentSamples,
        lang: arabic ? 'ar' : 'en',
      );
    } catch (e, st) {
      dev.log(
        'AI gateway failed, switching to offline ECU + RuleEngine report: $e',
        stackTrace: st,
        name: 'RunDiagnosticScanUseCase',
      );
      return null;
    }
  }

  static String _insufficientEvidenceExplanation({required bool arabic}) {
    return arabic
        ? 'لم تصل قراءات حساسات كافية من كمبيوتر السيارة لتأكيد سلامة المركبة. تأكد من تشغيل الإشعال واستقرار اتصال المحول ثم أعد الفحص.'
        : 'Insufficient live ECU sensor readings were received to certify vehicle health. Ensure ignition is ON, verify adapter stability, and re-run the scan.';
  }

  static List<String> _insufficientEvidenceNextSteps({required bool arabic}) {
    return [
      arabic
          ? 'تحقق من تثبيت محول OBD-II وتشغيل مفتاح الإشعال (Ignition ON) ثم أعد المحاولة.'
          : 'Confirm the OBD-II adapter is seated with Ignition ON and re-run the diagnostic scan.',
    ];
  }

  static List<DtcFault> _localizeKnownDtcsArabic(List<DtcFault> dtcs) {
    const arDescriptions = <String, String>{
      'P0301': 'تقطيع في احتراق الأسطوانة رقم 1',
      'P0303': 'تقطيع في احتراق الأسطوانة رقم 3',
      'P0171': 'خليط الوقود فقير جداً (بنك 1)',
      'P0420': 'كفاءة المحول الحفاز أقل من الحد المطلوب (بنك 1)',
      'P0562': 'انخفاض جهد نظام الشحن / البطارية',
      'P0217': 'ارتفاع مفرط في حرارة سائل تبريد المحرك',
      'P0101': 'انحراف قراءة حساس تدفق الهواء MAF',
      'P0133': 'بطء استجابة حساس الأكسجين الأمامي (B1S1)',
      'P0128': 'حرارة سائل التبريد أقل من درجة فتح الثرموستات',
      'P0401': 'ضعف تدفق نظام إعادة تدوير العادم EGR',
      'P0442': 'تسريب بسيط في نظام أبخرة الوقود EVAP',
      'P0505': 'خلل في نظام التحكم في سرعة الخمول (Idle)',
      'P0113': 'ارتفاع جهد دائرة حساس حرارة الهواء الداخل IAT',
      'P0500': 'عطل في حساس سرعة المركبة VSS',
    };
    const arSystems = <String, String>{
      'Powertrain': 'منظومة الحركة والمحرك',
      'Fuel & Air Metering': 'نظام الوقود والهواء',
      'Cooling System': 'نظام التبريد',
      'Charging / Electrical': 'منظومة الشحن والكهرباء',
      'Emissions': 'منظومة العادم والانبعاثات',
      'Fuel System': 'نظام ضخ الوقود',
      'Evaporative Emissions': 'نظام تبخير الوقود',
      'Idle Control': 'التحكم في ثبات المحرك',
      'Powertrain / Speed Sensor': 'حساس سرعة المركبة',
    };

    return dtcs
        .map(
          (d) => DtcFault(
            code: d.code,
            system: arSystems[d.system] ?? d.system,
            description: arDescriptions[d.code] ?? d.description,
            severity: d.severity,
          ),
        )
        .toList();
  }

  static String _offlineExplanation({
    required List<DtcFault> dtcs,
    required List<RuleViolation> violations,
    required bool arabic,
  }) {
    final parts = <String>[];
    if (violations.isNotEmpty) {
      parts.add(violations.map((v) => v.description).join(' '));
    }
    if (dtcs.isNotEmpty) {
      final formattedCodes =
          dtcs.map((d) => '${d.code} (${d.description})').join(arabic ? '، ' : ', ');
      parts.add(
        arabic
            ? 'الأكواد المسجلة من كمبيوتر السيارة: $formattedCodes.'
            : 'ECU reported fault code(s): $formattedCodes.',
      );
    }
    if (dtcs.isEmpty && violations.isEmpty) {
      return arabic
          ? 'لم يتم رصد أكواد أعطال أو تجاوزات لقواعد الأمان المحلية. التحليل السحابي غير متاح حالياً بدون إنترنت.'
          : 'No ECU fault codes or local RuleEngine threshold violations detected. Cloud AI analysis requires an internet connection.';
    }
    parts.add(
      arabic
          ? 'التحليل الذكي غير متاح حالياً (لا يوجد اتصال بالإنترنت)، لذا لم يتم توليد أسباب احتمالية بالذكاء الاصطناعي. أعد المحاولة عند توفر الإنترنت.'
          : 'Cloud AI analysis is unavailable offline, so probabilistic root causes were not synthesized. Reconnect to the internet and retry for full AI analysis.',
    );
    return parts.join('\n\n');
  }

  static List<String> _offlineNextSteps({
    required List<DtcFault> dtcs,
    required List<RuleViolation> violations,
    required bool arabic,
  }) {
    if (violations.any((v) => v.severity == DtcSeverity.critical)) {
      return [
        arabic
            ? 'أوقف السيارة في مكان آمن وأطفئ المحرك فوراً لتفادي تلف المحرك، واطلب الفحص الفني قبل متابعة القيادة.'
            : 'Pull over safely and shut down the engine immediately to prevent severe mechanical damage.',
      ];
    }
    if (violations.isNotEmpty) {
      return [violations.first.description];
    }
    if (dtcs.isEmpty) {
      return [
        arabic
            ? 'تابع القيادة بشكل طبيعي، وأعد التحليل بالذكاء الاصطناعي عند توفر الإنترنت لمراجعة الاتجاهات التنبؤية.'
            : 'No immediate action required locally. Reconnect online if you want AI predictive trend analysis.',
      ];
    }
    final codes = dtcs.map((d) => d.code).join(', ');
    return [
      arabic
          ? 'اتصل بالإنترنت واضغط «إعادة محاولة التحليل الذكي»، أو اعرض الأكواد المسجلة ($codes) على فني صيانة معتمد.'
          : 'Connect to the internet and tap Retry AI Analysis, or share scanned ECU code(s) ($codes) with a certified technician.',
    ];
  }
}
