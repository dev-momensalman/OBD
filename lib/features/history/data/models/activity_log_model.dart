import '../../domain/entities/activity_log_entity.dart';

class ActivityLogModel extends ActivityLogEntity {
  const ActivityLogModel({
    required super.id,
    required super.date,
    required super.title,
    required super.subtitle,
    required super.healthScore,
    required super.isWarning,
    required super.severity,
    super.detectedDtcs,
    super.sensorsRecorded,
  });

  factory ActivityLogModel.fromFlexibleJson(Map<String, dynamic> json) {
    final severityRaw =
        (json['severity'] ?? json['OverallSeverity'] ?? 'Normal').toString();
    final isWarningFlag = json['is_warning'] as bool? ??
        json['isWarning'] as bool? ??
        (severityRaw.toLowerCase() == 'warning' ||
            severityRaw.toLowerCase() == 'critical');
    final normalized = <String, dynamic>{
      'id': (json['id'] ?? json['Id'] ?? '').toString(),
      'date': (json['date'] ??
              json['created_at'] ??
              json['CreatedAt'] ??
              json['ScannedAt'] ??
              '')
          .toString(),
      'title': (json['title'] ?? json['Title'] ?? json['AiSummary'] ?? 'Diagnostic Scan').toString(),
      'subtitle':
          (json['subtitle'] ?? json['Subtitle'] ?? json['Summary'] ?? '').toString(),
      'health_score':
          json['health_score'] ?? json['healthScore'] ?? json['HealthScore'] ?? 100,
      'is_warning': isWarningFlag,
      'severity': severityRaw,
      'detected_dtcs': json['detected_dtcs'] ?? json['DtcCodes'] ?? const <dynamic>[],
      'sensors_recorded':
          json['sensors_recorded'] ?? json['SensorsRecorded'] ?? 0,
    };
    return ActivityLogModel.fromJson(normalized);
  }

  factory ActivityLogModel.fromJson(Map<String, dynamic> json) {
    return ActivityLogModel(
      id: json['id'] as String? ?? '',
      date: json['date'] as String? ?? json['created_at'] as String? ?? '',
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String? ?? '',
      healthScore: json['health_score'] as int? ?? json['healthScore'] as int? ?? 100,
      isWarning: json['is_warning'] as bool? ?? json['isWarning'] as bool? ?? false,
      severity: json['severity'] as String? ?? 'Normal',
      detectedDtcs: (json['detected_dtcs'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      sensorsRecorded: json['sensors_recorded'] as int? ?? json['sensorsRecorded'] as int? ?? 0,
    );
  }

  factory ActivityLogModel.fromEntity(ActivityLogEntity entity) {
    return ActivityLogModel(
      id: entity.id,
      date: entity.date,
      title: entity.title,
      subtitle: entity.subtitle,
      healthScore: entity.healthScore,
      isWarning: entity.isWarning,
      severity: entity.severity,
      detectedDtcs: entity.detectedDtcs,
      sensorsRecorded: entity.sensorsRecorded,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date,
      'title': title,
      'subtitle': subtitle,
      'health_score': healthScore,
      'is_warning': isWarning,
      'severity': severity,
      'detected_dtcs': detectedDtcs,
      'sensors_recorded': sensorsRecorded,
    };
  }
}
