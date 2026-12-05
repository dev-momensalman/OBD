import '../../domain/entities/dtc_fault.dart';

class DtcFaultModel extends DtcFault {
  const DtcFaultModel({
    required super.code,
    required super.system,
    required super.description,
    required super.severity,
    super.urgency = DtcUrgency.unknown,
  });

  factory DtcFaultModel.fromJson(Map<String, dynamic> json) {
    final severity = DtcSeverity.values.firstWhere(
      (e) => e.name == json['severity'],
      orElse: () => DtcSeverity.unknown,
    );
    final urgency = DtcUrgency.values.firstWhere(
      (e) => e.name == json['urgency'],
      orElse: () => DtcUrgency.unknown,
    );
    return DtcFaultModel(
      code: (json['code'] ?? '').toString(),
      system: (json['system'] ?? 'Powertrain').toString(),
      description: (json['description'] ?? '').toString(),
      severity: severity,
      urgency: urgency,
    );
  }

  Map<String, dynamic> toJson() => {
        'code': code,
        'system': system,
        'description': description,
        'severity': severity.name,
        'urgency': urgency.name,
      };

  DtcFault toEntity() => DtcFault(
        code: code,
        system: system,
        description: description,
        severity: severity,
        urgency: urgency,
      );
}
