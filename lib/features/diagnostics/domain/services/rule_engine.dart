import '../entities/dtc_fault.dart';
import '../entities/measured_evidence.dart';

enum EvidenceLevel { complete, partial, insufficient }

class RuleViolation {
  final String ruleName;
  final String description;
  final DtcSeverity severity;
  final String sourceReference;

  const RuleViolation({
    required this.ruleName,
    required this.description,
    required this.severity,
    this.sourceReference = 'SAE J1979 / OEM Safety Threshold',
  });
}

class RuleEngine {
  static const int minCoreReadingsForScore = 2;
  static const int minCoreReadingsForComplete = 4;

  const RuleEngine();

  /// Returns the number of core physical sensor channels present in [evidence].
  static int countPresentCoreSensors(MeasuredEvidence evidence) {
    var count = 0;
    if (evidence.coolantTempC != null) count++;
    if (evidence.batteryVoltage != null) count++;
    if (evidence.engineRpm != null) count++;
    if (evidence.vehicleSpeedKmH != null) count++;
    if (evidence.engineLoadPercent != null) count++;
    return count;
  }

  /// Classifies telemetry evidence completeness independently of DTC count.
  static EvidenceLevel evaluateEvidenceLevel(MeasuredEvidence evidence) {
    final present = countPresentCoreSensors(evidence);
    if (present >= minCoreReadingsForComplete) return EvidenceLevel.complete;
    if (present >= minCoreReadingsForScore) return EvidenceLevel.partial;
    return EvidenceLevel.insufficient;
  }

  /// Evidence completeness gate: requires at least [minCoreReadingsForScore]
  /// core sensor channels to consider telemetry baseline minimally sufficient.
  static bool hasSufficientEvidence(MeasuredEvidence evidence) {
    return countPresentCoreSensors(evidence) >= minCoreReadingsForScore;
  }

  /// Evaluates deterministic automotive rules on physical sensor telemetry.
  ///
  /// Threshold provenance:
  /// - Coolant >= 115°C critical / >= 105°C warning: pressurized 50/50 glycol
  ///   boil/head-gasket margin above typical 88–98°C thermostat regulation.
  /// - Voltage < 11.8V while RPM > 600: alternator output below loaded battery
  ///   resting voltage (~12.6V) indicating charging circuit fault.
  /// - |LTFT| > 20%: beyond closed-loop stoichiometric adaptation window (±10%).
  List<RuleViolation> evaluate(
    MeasuredEvidence evidence, {
    bool isArabic = false,
  }) {
    final violations = <RuleViolation>[];

    // Rule 1: Critical Engine Overheating (>= 115°C) / Warning (>= 105°C)
    if (evidence.coolantTempC != null && evidence.coolantTempC! >= 115.0) {
      violations.add(RuleViolation(
        ruleName: 'RULE_CRITICAL_OVERHEAT',
        description: isArabic
            ? 'حرارة سائل التبريد تجاوزت 115°C. يجب إيقاف المحرك فوراً لتجنب تلف وش السلندر.'
            : 'Engine coolant exceeds 115°C. Immediate shutdown required to prevent head gasket failure.',
        severity: DtcSeverity.critical,
        sourceReference: 'Coolant Thermal Safety Threshold (>= 115°C)',
      ));
    } else if (evidence.coolantTempC != null && evidence.coolantTempC! >= 105.0) {
      violations.add(RuleViolation(
        ruleName: 'RULE_WARNING_OVERHEAT',
        description: isArabic
            ? 'حرارة سائل التبريد ارتفعت فوق 105°C. يُنصح بفحص مروحة التبريد والثرموستات.'
            : 'Engine coolant elevated above 105°C. Cooling fan or thermostat requires inspection.',
        severity: DtcSeverity.warning,
        sourceReference: 'Coolant Thermal Warning Threshold (>= 105°C)',
      ));
    }

    // Rule 2: Alternator / Battery Under-Voltage (< 11.8V while running)
    if (evidence.batteryVoltage != null &&
        evidence.engineRpm != null &&
        evidence.engineRpm! > 600 &&
        evidence.batteryVoltage! < 11.8) {
      violations.add(RuleViolation(
        ruleName: 'RULE_CHARGING_SYSTEM_FAIL',
        description: isArabic
            ? 'جهد البطارية أقل من 11.8V أثناء دوران المحرك. خلل محتمل في الدينامو أو دائرة الشحن.'
            : 'Battery voltage below 11.8V while engine is running. Charging system / alternator failure.',
        severity: DtcSeverity.warning,
        sourceReference: 'Alternator Charging Threshold (< 11.8V at RPM > 600)',
      ));
    }

    // Rule 3: Extreme Long-Term Fuel Trim Drift (> ±20%)
    if (evidence.longTermFuelTrimPercent != null &&
        (evidence.longTermFuelTrimPercent! > 20.0 ||
            evidence.longTermFuelTrimPercent! < -20.0)) {
      violations.add(RuleViolation(
        ruleName: 'RULE_FUEL_TRIM_DRIFT',
        description: isArabic
            ? 'تصحيح الوقود طويل المدى تجاوز الحد الطبيعي (±20%). اشتباه في تسريب هواء أو حساس MAF.'
            : 'Fuel trim exceeding stoichiometric adaptation limits (±20%). Probable vacuum leak or MAF failure.',
        severity: DtcSeverity.warning,
        sourceReference: 'SAE J1979 Fuel Trim Adaptation Limit (±20%)',
      ));
    }

    return violations;
  }

  /// Application heuristic health index (5..100), strictly gated by sensor completeness.
  ///
  /// Note: This is an in-app weighted penalty summary derived from triggered
  /// safety rules and DTC severity counts, NOT an OEM-certified prognostic rating.
  /// Returns `null` whenever [hasSufficientEvidence] is false, regardless of
  /// whether DTCs or rule violations were detected, so sparse scans never display
  /// a misleading aggregate health score.
  int? computeEvidenceBasedHealthScore({
    required MeasuredEvidence evidence,
    required List<DtcFault> dtcs,
    required List<RuleViolation> violations,
  }) {
    if (!hasSufficientEvidence(evidence)) {
      return null;
    }

    var score = 100;
    for (final v in violations) {
      score -= v.severity == DtcSeverity.critical ? 45 : 18;
    }
    for (final d in dtcs) {
      score -= switch (d.severity) {
        DtcSeverity.critical => 30,
        DtcSeverity.warning => 12,
        DtcSeverity.info || DtcSeverity.unknown => 6,
        DtcSeverity.healthy => 0,
      };
    }

    return score.clamp(5, 100);
  }
}
