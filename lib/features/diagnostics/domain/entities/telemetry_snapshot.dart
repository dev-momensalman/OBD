import 'package:equatable/equatable.dart';

enum TelemetrySource { physicalBle, simulator, unknown }

class TelemetrySnapshot extends Equatable {
  final double? engineRpm;
  final double? vehicleSpeedKmH;
  final double? coolantTempC;
  final double? batteryVoltage;
  final double? engineLoadPercent;
  final double? shortTermFuelTrimPercent;
  final double? longTermFuelTrimPercent;
  final double? throttlePositionPercent;
  final double? mapKpa;
  final DateTime timestamp;
  final bool isTimestampVerified;
  final TelemetrySource source;

  const TelemetrySnapshot({
    this.engineRpm,
    this.vehicleSpeedKmH,
    this.coolantTempC,
    this.batteryVoltage,
    this.engineLoadPercent,
    this.shortTermFuelTrimPercent,
    this.longTermFuelTrimPercent,
    this.throttlePositionPercent,
    this.mapKpa,
    required this.timestamp,
    this.isTimestampVerified = true,
    this.source = TelemetrySource.unknown,
  });

  bool get isOverheating => coolantTempC != null && coolantTempC! >= 105.0;
  bool get isCriticalOverheat => coolantTempC != null && coolantTempC! >= 115.0;
  bool get isLowBattery => batteryVoltage != null && batteryVoltage! < 11.8;

  int get coreReadingCount {
    var count = 0;
    if (engineRpm != null) count++;
    if (vehicleSpeedKmH != null) count++;
    if (coolantTempC != null) count++;
    if (batteryVoltage != null) count++;
    if (engineLoadPercent != null) count++;
    return count;
  }

  @override
  List<Object?> get props => [
        engineRpm,
        vehicleSpeedKmH,
        coolantTempC,
        batteryVoltage,
        engineLoadPercent,
        shortTermFuelTrimPercent,
        longTermFuelTrimPercent,
        throttlePositionPercent,
        mapKpa,
        timestamp,
        isTimestampVerified,
        source,
      ];
}
