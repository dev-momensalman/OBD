import '../../domain/entities/ai_scenario.dart';
import '../../domain/entities/dtc_fault.dart';
import '../models/dtc_fault_model.dart';

/// Defines deterministic sensor baselines and simulated DTC payloads aligned
/// with the 16 live scenarios exposed by `GET /api/scenarios`.
class SimulationScenarioPreset {
  final AiScenario metadata;
  final List<DtcFaultModel> dtcs;
  final double baseRpm;
  final double peakRpmDelta;
  final double baseSpeed;
  final double peakSpeed;
  final double baseCoolantC;
  final double coolantSwingC;
  final double baseVoltage;
  final double baseLoadPercent;
  final double stftPercent;
  final double ltftPercent;

  const SimulationScenarioPreset({
    required this.metadata,
    required this.dtcs,
    required this.baseRpm,
    required this.peakRpmDelta,
    required this.baseSpeed,
    required this.peakSpeed,
    required this.baseCoolantC,
    required this.coolantSwingC,
    required this.baseVoltage,
    required this.baseLoadPercent,
    required this.stftPercent,
    required this.ltftPercent,
  });
}

class SimulationScenarioCatalog {
  SimulationScenarioCatalog._();

  static const String defaultKey = 'default';

  static final List<SimulationScenarioPreset> presets = [
    SimulationScenarioPreset(
      metadata: const AiScenario(
        key: 'normal',
        titleAr: 'سيارة سليمة',
        titleEn: 'Healthy vehicle',
      ),
      dtcs: const [],
      baseRpm: 780,
      peakRpmDelta: 3400,
      baseSpeed: 0,
      peakSpeed: 120,
      baseCoolantC: 90,
      coolantSwingC: 5,
      baseVoltage: 14.1,
      baseLoadPercent: 20,
      stftPercent: 0.8,
      ltftPercent: 1.2,
    ),
    SimulationScenarioPreset(
      metadata: const AiScenario(
        key: 'misfire',
        titleAr: 'تقطيع في السلندر 3',
        titleEn: 'Cylinder 3 misfire',
      ),
      dtcs: const [
        DtcFaultModel(
          code: 'P0303',
          system: 'Powertrain',
          description: 'Cylinder 3 Misfire Detected',
          severity: DtcSeverity.warning,
        ),
      ],
      baseRpm: 840,
      peakRpmDelta: 3200,
      baseSpeed: 0,
      peakSpeed: 95,
      baseCoolantC: 95,
      coolantSwingC: 7,
      baseVoltage: 13.8,
      baseLoadPercent: 34,
      stftPercent: 8.5,
      ltftPercent: 11.4,
    ),
    SimulationScenarioPreset(
      metadata: const AiScenario(
        key: 'overheating',
        titleAr: 'ارتفاع حرارة المحرك',
        titleEn: 'Engine overheating',
      ),
      dtcs: const [
        DtcFaultModel(
          code: 'P0217',
          system: 'Cooling System',
          description: 'Engine Coolant Over Temperature Condition',
          severity: DtcSeverity.critical,
        ),
      ],
      baseRpm: 1050,
      peakRpmDelta: 2900,
      baseSpeed: 0,
      peakSpeed: 80,
      baseCoolantC: 116,
      coolantSwingC: 4,
      baseVoltage: 13.6,
      baseLoadPercent: 48,
      stftPercent: 3.1,
      ltftPercent: 4.5,
    ),
    SimulationScenarioPreset(
      metadata: const AiScenario(
        key: 'charging',
        titleAr: 'ضعف الشحن (الدينامو)',
        titleEn: 'Charging system fault',
      ),
      dtcs: const [
        DtcFaultModel(
          code: 'P0562',
          system: 'Charging / Electrical',
          description: 'System Voltage Low',
          severity: DtcSeverity.warning,
        ),
      ],
      baseRpm: 800,
      peakRpmDelta: 2600,
      baseSpeed: 0,
      peakSpeed: 75,
      baseCoolantC: 91,
      coolantSwingC: 4,
      baseVoltage: 11.4,
      baseLoadPercent: 25,
      stftPercent: 1.5,
      ltftPercent: 2.0,
    ),
    SimulationScenarioPreset(
      metadata: const AiScenario(
        key: 'vacuum_leak',
        titleAr: 'تسريب هواء (فاكيوم)',
        titleEn: 'Vacuum leak',
      ),
      dtcs: const [
        DtcFaultModel(
          code: 'P0171',
          system: 'Fuel & Air Metering',
          description: 'System Too Lean (Bank 1)',
          severity: DtcSeverity.warning,
        ),
      ],
      baseRpm: 920,
      peakRpmDelta: 3100,
      baseSpeed: 0,
      peakSpeed: 100,
      baseCoolantC: 93,
      coolantSwingC: 5,
      baseVoltage: 14.0,
      baseLoadPercent: 24,
      stftPercent: 12.6,
      ltftPercent: 22.4,
    ),
    SimulationScenarioPreset(
      metadata: const AiScenario(
        key: 'catalyst',
        titleAr: 'كفاءة الشكمان (الكتلايزر) ضعيفة',
        titleEn: 'Catalyst efficiency below threshold',
      ),
      dtcs: const [
        DtcFaultModel(
          code: 'P0420',
          system: 'Emissions',
          description: 'Catalyst System Efficiency Below Threshold (Bank 1)',
          severity: DtcSeverity.warning,
        ),
      ],
      baseRpm: 800,
      peakRpmDelta: 3500,
      baseSpeed: 0,
      peakSpeed: 115,
      baseCoolantC: 92,
      coolantSwingC: 4,
      baseVoltage: 14.1,
      baseLoadPercent: 26,
      stftPercent: 2.4,
      ltftPercent: 4.1,
    ),
    SimulationScenarioPreset(
      metadata: const AiScenario(
        key: 'maf_dirty',
        titleAr: 'حساس MAF متسخ',
        titleEn: 'Dirty / under-reading MAF sensor',
      ),
      dtcs: const [
        DtcFaultModel(
          code: 'P0101',
          system: 'Fuel & Air Metering',
          description: 'Mass Air Flow Circuit Range/Performance',
          severity: DtcSeverity.warning,
        ),
      ],
      baseRpm: 790,
      peakRpmDelta: 3100,
      baseSpeed: 0,
      peakSpeed: 100,
      baseCoolantC: 91,
      coolantSwingC: 4,
      baseVoltage: 14.0,
      baseLoadPercent: 28,
      stftPercent: 9.8,
      ltftPercent: 16.5,
    ),
    SimulationScenarioPreset(
      metadata: const AiScenario(
        key: 'fuel_delivery',
        titleAr: 'ضعف طلمبة البنزين / الفلتر',
        titleEn: 'Weak fuel delivery',
      ),
      dtcs: const [
        DtcFaultModel(
          code: 'P0171',
          system: 'Fuel System',
          description: 'System Too Lean / Low Fuel Pressure',
          severity: DtcSeverity.warning,
        ),
      ],
      baseRpm: 810,
      peakRpmDelta: 2800,
      baseSpeed: 0,
      peakSpeed: 90,
      baseCoolantC: 94,
      coolantSwingC: 5,
      baseVoltage: 13.9,
      baseLoadPercent: 32,
      stftPercent: 14.5,
      ltftPercent: 23.8,
    ),
    SimulationScenarioPreset(
      metadata: const AiScenario(
        key: 'o2_slow',
        titleAr: 'حساس الأكسجين الأمامي بطيء',
        titleEn: 'Slow upstream O2 sensor',
      ),
      dtcs: const [
        DtcFaultModel(
          code: 'P0133',
          system: 'Emissions',
          description: 'O2 Sensor Circuit Slow Response (Bank 1 Sensor 1)',
          severity: DtcSeverity.info,
        ),
      ],
      baseRpm: 790,
      peakRpmDelta: 3300,
      baseSpeed: 0,
      peakSpeed: 110,
      baseCoolantC: 91,
      coolantSwingC: 4,
      baseVoltage: 14.1,
      baseLoadPercent: 24,
      stftPercent: 6.4,
      ltftPercent: 8.2,
    ),
    SimulationScenarioPreset(
      metadata: const AiScenario(
        key: 'thermostat',
        titleAr: 'الثرموستات مفتوح باستمرار',
        titleEn: 'Thermostat stuck open',
      ),
      dtcs: const [
        DtcFaultModel(
          code: 'P0128',
          system: 'Cooling System',
          description: 'Coolant Temperature Below Thermostat Regulating Temperature',
          severity: DtcSeverity.info,
        ),
      ],
      baseRpm: 830,
      peakRpmDelta: 3300,
      baseSpeed: 0,
      peakSpeed: 110,
      baseCoolantC: 68,
      coolantSwingC: 4,
      baseVoltage: 14.1,
      baseLoadPercent: 22,
      stftPercent: 4.5,
      ltftPercent: 6.0,
    ),
    SimulationScenarioPreset(
      metadata: const AiScenario(
        key: 'catalyst_lean',
        titleAr: 'P0420 بسبب خلط فقير (تسريب عادم/هواء)',
        titleEn: 'P0420 caused by lean condition',
      ),
      dtcs: const [
        DtcFaultModel(
          code: 'P0420',
          system: 'Emissions',
          description: 'Catalyst System Efficiency Below Threshold',
          severity: DtcSeverity.warning,
        ),
        DtcFaultModel(
          code: 'P0171',
          system: 'Fuel & Air Metering',
          description: 'System Too Lean (Bank 1)',
          severity: DtcSeverity.warning,
        ),
      ],
      baseRpm: 840,
      peakRpmDelta: 3300,
      baseSpeed: 0,
      peakSpeed: 110,
      baseCoolantC: 93,
      coolantSwingC: 5,
      baseVoltage: 14.0,
      baseLoadPercent: 29,
      stftPercent: 10.2,
      ltftPercent: 19.4,
    ),
    SimulationScenarioPreset(
      metadata: const AiScenario(
        key: 'egr_fault',
        titleAr: 'عطل صمام EGR',
        titleEn: 'EGR insufficient flow',
      ),
      dtcs: const [
        DtcFaultModel(
          code: 'P0401',
          system: 'Emissions',
          description: 'Exhaust Gas Recirculation Flow Insufficient',
          severity: DtcSeverity.warning,
        ),
      ],
      baseRpm: 800,
      peakRpmDelta: 3200,
      baseSpeed: 0,
      peakSpeed: 105,
      baseCoolantC: 96,
      coolantSwingC: 5,
      baseVoltage: 14.0,
      baseLoadPercent: 30,
      stftPercent: -4.2,
      ltftPercent: -6.8,
    ),
    SimulationScenarioPreset(
      metadata: const AiScenario(
        key: 'evap_leak',
        titleAr: 'تسريب نظام EVAP',
        titleEn: 'EVAP system leak',
      ),
      dtcs: const [
        DtcFaultModel(
          code: 'P0442',
          system: 'Evaporative Emissions',
          description: 'EVAP Emission Control System Small Leak Detected',
          severity: DtcSeverity.info,
        ),
      ],
      baseRpm: 780,
      peakRpmDelta: 3300,
      baseSpeed: 0,
      peakSpeed: 115,
      baseCoolantC: 90,
      coolantSwingC: 4,
      baseVoltage: 14.1,
      baseLoadPercent: 21,
      stftPercent: 2.1,
      ltftPercent: 3.4,
    ),
    SimulationScenarioPreset(
      metadata: const AiScenario(
        key: 'idle_fault',
        titleAr: 'عدم استقرار لفات الثبات',
        titleEn: 'Idle speed control malfunction',
      ),
      dtcs: const [
        DtcFaultModel(
          code: 'P0505',
          system: 'Idle Control',
          description: 'Idle Air Control System Malfunction',
          severity: DtcSeverity.warning,
        ),
      ],
      baseRpm: 1120,
      peakRpmDelta: 2700,
      baseSpeed: 0,
      peakSpeed: 85,
      baseCoolantC: 92,
      coolantSwingC: 4,
      baseVoltage: 13.8,
      baseLoadPercent: 31,
      stftPercent: 5.5,
      ltftPercent: 7.2,
    ),
    SimulationScenarioPreset(
      metadata: const AiScenario(
        key: 'sensor_iat',
        titleAr: 'عطل دائرة حساس حرارة الهواء',
        titleEn: 'IAT sensor circuit high',
      ),
      dtcs: const [
        DtcFaultModel(
          code: 'P0113',
          system: 'Fuel & Air Metering',
          description: 'Intake Air Temperature Sensor 1 Circuit High',
          severity: DtcSeverity.info,
        ),
      ],
      baseRpm: 790,
      peakRpmDelta: 3200,
      baseSpeed: 0,
      peakSpeed: 105,
      baseCoolantC: 91,
      coolantSwingC: 4,
      baseVoltage: 14.0,
      baseLoadPercent: 23,
      stftPercent: -3.5,
      ltftPercent: -5.1,
    ),
    SimulationScenarioPreset(
      metadata: const AiScenario(
        key: 'speed_sensor',
        titleAr: 'عطل حساس السرعة',
        titleEn: 'Vehicle speed sensor fault',
      ),
      dtcs: const [
        DtcFaultModel(
          code: 'P0500',
          system: 'Powertrain / Speed Sensor',
          description: 'Vehicle Speed Sensor "A" Malfunction',
          severity: DtcSeverity.warning,
        ),
      ],
      baseRpm: 1650,
      peakRpmDelta: 2400,
      baseSpeed: 0,
      peakSpeed: 0,
      baseCoolantC: 92,
      coolantSwingC: 4,
      baseVoltage: 14.0,
      baseLoadPercent: 27,
      stftPercent: 1.9,
      ltftPercent: 2.7,
    ),
  ];

  /// Legacy deterministic demo preset preserved when no scenario override is set.
  static const SimulationScenarioPreset defaultDemoPreset = SimulationScenarioPreset(
    metadata: AiScenario(
      key: defaultKey,
      titleAr: 'محاكاة الأعطال الافتراضية (P0301 + P0171)',
      titleEn: 'Default Diagnostic Simulation (P0301 + P0171)',
    ),
    dtcs: [
      DtcFaultModel(
        code: 'P0301',
        system: 'Powertrain',
        description: 'Cylinder 1 Misfire Detected',
        severity: DtcSeverity.warning,
      ),
      DtcFaultModel(
        code: 'P0171',
        system: 'Fuel & Air Metering',
        description: 'System Too Lean (Bank 1)',
        severity: DtcSeverity.info,
      ),
    ],
    baseRpm: 780,
    peakRpmDelta: 4650,
    baseSpeed: 0,
    peakSpeed: 145,
    baseCoolantC: 94.0,
    coolantSwingC: 11.0,
    baseVoltage: 14.1,
    baseLoadPercent: 20.0,
    stftPercent: 7.8,
    ltftPercent: 14.2,
  );

  static SimulationScenarioPreset byKey(String key) {
    for (final preset in presets) {
      if (preset.metadata.key == key) return preset;
    }
    return defaultDemoPreset;
  }

  static List<AiScenario> get allScenarios =>
      presets.map((p) => p.metadata).toList(growable: false);
}
