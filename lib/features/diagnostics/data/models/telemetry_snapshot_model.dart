import '../../domain/entities/telemetry_snapshot.dart';

class TelemetrySnapshotModel extends TelemetrySnapshot {
  const TelemetrySnapshotModel({
    super.engineRpm,
    super.vehicleSpeedKmH,
    super.coolantTempC,
    super.batteryVoltage,
    super.engineLoadPercent,
    super.shortTermFuelTrimPercent,
    super.longTermFuelTrimPercent,
    super.throttlePositionPercent,
    super.mapKpa,
    required super.timestamp,
    super.source = TelemetrySource.unknown,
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

  factory TelemetrySnapshotModel.fromJson(Map<String, dynamic> json) {
    final tsRaw = json['timestamp'];
    final timestamp = tsRaw is String
        ? (DateTime.tryParse(tsRaw) ?? DateTime.now())
        : DateTime.now();

    return TelemetrySnapshotModel(
      engineRpm: _toDoubleOrNull(json['engineRpm'] ?? json['rpm']),
      vehicleSpeedKmH: _toDoubleOrNull(json['vehicleSpeedKmH'] ?? json['speed']),
      coolantTempC: _toDoubleOrNull(json['coolantTempC'] ?? json['coolant_temp'] ?? json['ect']),
      batteryVoltage: _toDoubleOrNull(json['batteryVoltage'] ?? json['battery_v'] ?? json['voltage']),
      engineLoadPercent: _toDoubleOrNull(json['engineLoadPercent'] ?? json['engine_load'] ?? json['load']),
      shortTermFuelTrimPercent: _toDoubleOrNull(json['shortTermFuelTrimPercent'] ?? json['stft_b1'] ?? json['stft']),
      longTermFuelTrimPercent: _toDoubleOrNull(json['longTermFuelTrimPercent'] ?? json['ltft_b1'] ?? json['ltft']),
      throttlePositionPercent: _toDoubleOrNull(json['throttlePositionPercent'] ?? json['throttle']),
      mapKpa: _toDoubleOrNull(json['mapKpa'] ?? json['map_kpa']),
      timestamp: timestamp,
    );
  }

  Map<String, dynamic> toJson() => {
        'engineRpm': engineRpm,
        'vehicleSpeedKmH': vehicleSpeedKmH,
        'coolantTempC': coolantTempC,
        'batteryVoltage': batteryVoltage,
        'engineLoadPercent': engineLoadPercent,
        if (shortTermFuelTrimPercent != null)
          'shortTermFuelTrimPercent': shortTermFuelTrimPercent,
        if (longTermFuelTrimPercent != null)
          'longTermFuelTrimPercent': longTermFuelTrimPercent,
        if (throttlePositionPercent != null)
          'throttlePositionPercent': throttlePositionPercent,
        if (mapKpa != null) 'mapKpa': mapKpa,
        'timestamp': timestamp.toIso8601String(),
        'source': source.name,
      };

  TelemetrySnapshot toEntity() => TelemetrySnapshot(
        engineRpm: engineRpm,
        vehicleSpeedKmH: vehicleSpeedKmH,
        coolantTempC: coolantTempC,
        batteryVoltage: batteryVoltage,
        engineLoadPercent: engineLoadPercent,
        shortTermFuelTrimPercent: shortTermFuelTrimPercent,
        longTermFuelTrimPercent: longTermFuelTrimPercent,
        throttlePositionPercent: throttlePositionPercent,
        mapKpa: mapKpa,
        timestamp: timestamp,
        source: source,
      );
}
