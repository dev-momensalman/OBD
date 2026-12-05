import 'package:equatable/equatable.dart';

enum DtcSeverity { healthy, info, warning, critical, unknown }

enum DtcUrgency { immediateStop, serviceSoon, routineInspection, unknown }

class DtcFault extends Equatable {
  final String code;
  final String system;
  final String description;
  final DtcSeverity severity;
  final DtcUrgency urgency;

  const DtcFault({
    required this.code,
    required this.system,
    required this.description,
    required this.severity,
    this.urgency = DtcUrgency.unknown,
  });

  @override
  List<Object?> get props => [code, system, description, severity, urgency];
}
