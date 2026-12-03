import '../../domain/entities/measured_evidence.dart';

class MeasuredEvidenceModel extends MeasuredEvidence {
  const MeasuredEvidenceModel({
    required super.detectedDtcs,
    super.coolantTempC,
    super.batteryVoltage,
    super.engineRpm,
    super.vehicleSpeedKmH,
    super.engineLoadPercent,
    super.shortTermFuelTrimPercent,
    super.longTermFuelTrimPercent,
    required super.measuredAt,
  });

  static double? _toDoubleOrNull(dynamic value) {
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

  factory MeasuredEvidenceModel.fromJson(Map<String, dynamic> json) {
    final rawDtcs = json['detectedDtcs'];
    final dtcs = rawDtcs is List
        ? rawDtcs
            .where((e) => e != null && e.toString().trim().isNotEmpty)
            .map((e) => e.toString().trim().toUpperCase())
            .toList(growable: false)
        : const <String>[];

    final tsRaw = json['measuredAt'];
    final measuredAt = tsRaw is String
        ? (DateTime.tryParse(tsRaw) ?? DateTime.now())
        : DateTime.now();

    return MeasuredEvidenceModel(
      detectedDtcs: dtcs,
      coolantTempC: _toDoubleOrNull(json['coolantTempC']),
      batteryVoltage: _toDoubleOrNull(json['batteryVoltage']),
      engineRpm: _toDoubleOrNull(json['engineRpm']),
      vehicleSpeedKmH: _toDoubleOrNull(json['vehicleSpeedKmH']),
      engineLoadPercent: _toDoubleOrNull(json['engineLoadPercent']),
      shortTermFuelTrimPercent:
          _toDoubleOrNull(json['shortTermFuelTrimPercent']),
      longTermFuelTrimPercent: _toDoubleOrNull(json['longTermFuelTrimPercent']),
      measuredAt: measuredAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'detectedDtcs': detectedDtcs,
        'coolantTempC': coolantTempC,
        'batteryVoltage': batteryVoltage,
        'engineRpm': engineRpm,
        'vehicleSpeedKmH': vehicleSpeedKmH,
        'engineLoadPercent': engineLoadPercent,
        'shortTermFuelTrimPercent': shortTermFuelTrimPercent,
        'longTermFuelTrimPercent': longTermFuelTrimPercent,
        'measuredAt': measuredAt.toIso8601String(),
      };

  MeasuredEvidence toEntity() => MeasuredEvidence(
        detectedDtcs: detectedDtcs,
        coolantTempC: coolantTempC,
        batteryVoltage: batteryVoltage,
        engineRpm: engineRpm,
        vehicleSpeedKmH: vehicleSpeedKmH,
        engineLoadPercent: engineLoadPercent,
        shortTermFuelTrimPercent: shortTermFuelTrimPercent,
        longTermFuelTrimPercent: longTermFuelTrimPercent,
        measuredAt: measuredAt,
      );
}
