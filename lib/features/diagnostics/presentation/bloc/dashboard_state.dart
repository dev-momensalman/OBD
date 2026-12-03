import 'package:equatable/equatable.dart';
import 'package:obd_vision/features/diagnostics/domain/entities/connection_status.dart';
import 'package:obd_vision/features/diagnostics/domain/entities/diagnostic_report.dart';
import 'package:obd_vision/features/diagnostics/domain/entities/telemetry_snapshot.dart';

enum ScanStatus { idle, scanning, completed, error }

class DashboardState extends Equatable {
  final TelemetrySnapshot? telemetry;
  final ConnectionStatus connectionStatus;
  final bool isSimulatedMode;
  final ScanStatus scanStatus;
  final DiagnosticReport? latestReport;
  final String? errorMessage;
  final double maxSpeedKmH;
  final Duration sessionDuration;

  const DashboardState({
    this.telemetry,
    this.connectionStatus = ConnectionStatus.disconnected,
    this.isSimulatedMode = true,
    this.scanStatus = ScanStatus.idle,
    this.latestReport,
    this.errorMessage,
    this.maxSpeedKmH = 0.0,
    this.sessionDuration = Duration.zero,
  });

  bool get isConnected => connectionStatus == ConnectionStatus.connected;

  DashboardState copyWith({
    TelemetrySnapshot? telemetry,
    bool clearTelemetry = false,
    ConnectionStatus? connectionStatus,
    bool? isSimulatedMode,
    ScanStatus? scanStatus,
    DiagnosticReport? latestReport,
    String? errorMessage,
    bool clearError = false,
    double? maxSpeedKmH,
    Duration? sessionDuration,
  }) {
    return DashboardState(
      telemetry: clearTelemetry ? null : (telemetry ?? this.telemetry),
      connectionStatus: connectionStatus ?? this.connectionStatus,
      isSimulatedMode: isSimulatedMode ?? this.isSimulatedMode,
      scanStatus: scanStatus ?? this.scanStatus,
      latestReport: latestReport ?? this.latestReport,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      maxSpeedKmH: maxSpeedKmH ?? this.maxSpeedKmH,
      sessionDuration: sessionDuration ?? this.sessionDuration,
    );
  }

  @override
  List<Object?> get props => [
        telemetry,
        connectionStatus,
        isSimulatedMode,
        scanStatus,
        latestReport,
        errorMessage,
        maxSpeedKmH,
        sessionDuration,
      ];
}
