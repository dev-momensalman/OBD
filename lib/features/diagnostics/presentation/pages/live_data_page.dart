import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:obd_vision/core/constants/app_routes.dart';
import 'package:obd_vision/core/utils/bloc_lookup.dart';
import 'package:obd_vision/core/utils/l10n_extensions.dart';
import '../bloc/dashboard_cubit.dart';
import '../bloc/dashboard_state.dart';

/// Authentic Live Data Telemetry Screen matching Figma Node 269:774
/// Subscribes to [DashboardCubit] live stream, displays `--` when a sensor PID is
/// unavailable or unsupported instead of fabricating defaults, and supports Pause/Resume.
class LiveDataPage extends StatefulWidget {
  const LiveDataPage({super.key});

  @override
  State<LiveDataPage> createState() => _LiveDataPageState();
}

class _LiveDataPageState extends State<LiveDataPage> {
  bool _isPaused = false;

  int? _frozenRpm;
  double? _frozenVoltage;
  int? _frozenFuelTrim;
  int? _frozenEngineLoad;
  int? _frozenCoolantTemp;
  int? _frozenSpeed;
  int? _frozenThrottle;
  int? _frozenMapPressure;

  void _togglePause(DashboardState? dashboardState) {
    setState(() {
      _isPaused = !_isPaused;
      if (_isPaused) {
        final t = dashboardState?.telemetry;
        _frozenRpm = t?.engineRpm?.toInt();
        _frozenVoltage = t?.batteryVoltage;
        _frozenFuelTrim = t?.shortTermFuelTrimPercent?.round();
        _frozenEngineLoad = t?.engineLoadPercent?.toInt();
        _frozenCoolantTemp = t?.coolantTempC?.toInt();
        _frozenSpeed = t?.vehicleSpeedKmH?.toInt();
        _frozenThrottle = t?.throttlePositionPercent?.round();
        _frozenMapPressure = t?.mapKpa?.round();
      } else {
        _frozenRpm = null;
        _frozenVoltage = null;
        _frozenFuelTrim = null;
        _frozenEngineLoad = null;
        _frozenCoolantTemp = null;
        _frozenSpeed = null;
        _frozenThrottle = null;
        _frozenMapPressure = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final settings = watchSettingsState(context);
    final dashboardState = context.watchOrNull<DashboardCubit>()?.state;
    final live = dashboardState?.telemetry;

    final rpm = _isPaused ? _frozenRpm : live?.engineRpm?.toInt();
    final voltage = _isPaused ? _frozenVoltage : live?.batteryVoltage;
    final fuelTrim =
        _isPaused ? _frozenFuelTrim : live?.shortTermFuelTrimPercent?.round();
    final engineLoad =
        _isPaused ? _frozenEngineLoad : live?.engineLoadPercent?.toInt();
    final coolantTemp =
        _isPaused ? _frozenCoolantTemp : live?.coolantTempC?.toInt();
    final speed =
        _isPaused ? _frozenSpeed : live?.vehicleSpeedKmH?.toInt();
    final throttle =
        _isPaused ? _frozenThrottle : live?.throttlePositionPercent?.round();
    final mapPressure =
        _isPaused ? _frozenMapPressure : live?.mapKpa?.round();

    final displayCoolant = coolantTemp == null
        ? null
        : (settings.usesFahrenheit
            ? ((coolantTemp * 9.0 / 5.0) + 32.0).toInt()
            : coolantTemp);
    final displaySpeed = speed == null
        ? null
        : (settings.usesMiles ? (speed * 0.621371).toInt() : speed);
    final speedUnit = settings.usesMiles ? 'mph' : 'Km / h';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(context.backIcon,
              color: const Color(0xFF242424), size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          l10n.liveDataTitle,
          style: GoogleFonts.inter(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF242424),
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Telemetry Grid (Figma Node 274:492)
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: 0.95,
                  children: [
                    _buildGaugeCard(
                      title: l10n.liveSensorEngineSpeed,
                      status: rpm == null ? '--' : l10n.statusNormal,
                      statusColor: rpm == null
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF1FC16B),
                      unit: l10n.unitRpm,
                      value: rpm?.toString() ?? '--',
                      progress:
                          rpm == null ? 0.0 : (rpm / 3000).clamp(0.0, 1.0),
                      gaugeColor: rpm == null
                          ? const Color(0xFFCBD5E1)
                          : const Color(0xFF1FC16B),
                    ),
                    _buildGaugeCard(
                      title: l10n.liveSensorBattery,
                      status: voltage == null
                          ? '--'
                          : (voltage < 11.8
                              ? l10n.statusHigh
                              : l10n.statusNormal),
                      statusColor: voltage == null
                          ? const Color(0xFF94A3B8)
                          : (voltage < 11.8
                              ? const Color(0xFFD00416)
                              : const Color(0xFF1FC16B)),
                      unit: l10n.unitVolt,
                      value: voltage != null ? voltage.toStringAsFixed(1) : '--',
                      progress:
                          voltage == null ? 0.0 : (voltage / 16.0).clamp(0.0, 1.0),
                      gaugeColor: voltage == null
                          ? const Color(0xFFCBD5E1)
                          : (voltage < 11.8
                              ? const Color(0xFFD00416)
                              : const Color(0xFF1FC16B)),
                    ),
                    _buildGaugeCard(
                      title: l10n.liveSensorShortFuelTrim,
                      status: fuelTrim == null
                          ? '--'
                          : (fuelTrim.abs() > 15
                              ? l10n.statusHigh
                              : l10n.statusNormal),
                      statusColor: fuelTrim == null
                          ? const Color(0xFF94A3B8)
                          : (fuelTrim.abs() > 15
                              ? const Color(0xFFD00416)
                              : const Color(0xFF1FC16B)),
                      unit: '%',
                      value: fuelTrim == null
                          ? '--'
                          : (fuelTrim >= 0 ? '+$fuelTrim' : '$fuelTrim'),
                      progress: fuelTrim == null
                          ? 0.0
                          : (fuelTrim.abs() / 30).clamp(0.0, 1.0),
                      gaugeColor: fuelTrim == null
                          ? const Color(0xFFCBD5E1)
                          : (fuelTrim.abs() > 15
                              ? const Color(0xFFD00416)
                              : const Color(0xFF1FC16B)),
                    ),
                    _buildGaugeCard(
                      title: l10n.liveSensorEngineLoad,
                      status: engineLoad == null
                          ? '--'
                          : (engineLoad > 75
                              ? l10n.statusHigh
                              : l10n.statusMedium),
                      statusColor: engineLoad == null
                          ? const Color(0xFF94A3B8)
                          : (engineLoad > 75
                              ? const Color(0xFFD00416)
                              : const Color(0xFFDFB400)),
                      unit: '%',
                      value: engineLoad?.toString() ?? '--',
                      progress: engineLoad == null
                          ? 0.0
                          : (engineLoad / 100).clamp(0.0, 1.0),
                      gaugeColor: engineLoad == null
                          ? const Color(0xFFCBD5E1)
                          : const Color(0xFFDFB400),
                    ),
                    _buildGaugeCard(
                      title: l10n.liveSensorCoolantTemp,
                      status: coolantTemp == null
                          ? '--'
                          : (coolantTemp >= 105
                              ? l10n.statusHigh
                              : l10n.statusNormal),
                      statusColor: coolantTemp == null
                          ? const Color(0xFF94A3B8)
                          : (coolantTemp >= 105
                              ? const Color(0xFFD00416)
                              : const Color(0xFF1FC16B)),
                      unit: settings.tempUnit,
                      value: displayCoolant?.toString() ?? '--',
                      progress: coolantTemp == null
                          ? 0.0
                          : (coolantTemp / 120).clamp(0.0, 1.0),
                      gaugeColor: coolantTemp == null
                          ? const Color(0xFFCBD5E1)
                          : (coolantTemp >= 105
                              ? const Color(0xFFD00416)
                              : const Color(0xFF1FC16B)),
                    ),
                    _buildGaugeCard(
                      title: l10n.liveSensorVehicleSpeed,
                      status: speed == null ? '--' : l10n.statusNormal,
                      statusColor: speed == null
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF1FC16B),
                      unit: speedUnit,
                      value: displaySpeed?.toString() ?? '--',
                      progress:
                          speed == null ? 0.0 : (speed / 200).clamp(0.0, 1.0),
                      gaugeColor: speed == null
                          ? const Color(0xFFCBD5E1)
                          : const Color(0xFF1FC16B),
                    ),
                    _buildGaugeCard(
                      title: l10n.liveSensorThrottlePos,
                      status: throttle == null ? '--' : l10n.statusNormal,
                      statusColor: throttle == null
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF1FC16B),
                      unit: '%',
                      value: throttle?.toString() ?? '--',
                      progress: throttle == null
                          ? 0.0
                          : (throttle / 100).clamp(0.0, 1.0),
                      gaugeColor: throttle == null
                          ? const Color(0xFFCBD5E1)
                          : const Color(0xFF1FC16B),
                    ),
                    _buildGaugeCard(
                      title: l10n.liveSensorMapPressure,
                      status: mapPressure == null ? '--' : l10n.statusNormal,
                      statusColor: mapPressure == null
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF1FC16B),
                      unit: 'kPa',
                      value: mapPressure?.toString() ?? '--',
                      progress: mapPressure == null
                          ? 0.0
                          : (mapPressure / 100).clamp(0.0, 1.0),
                      gaugeColor: mapPressure == null
                          ? const Color(0xFFCBD5E1)
                          : const Color(0xFF1FC16B),
                    ),
                  ],
                ),
              ),
            ),

            // Bottom Actions: Pause & Run Diagnosis
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: OutlinedButton(
                        onPressed: () => _togglePause(dashboardState),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF003FB8),
                          side: const BorderSide(color: Color(0xFFD2D2D2)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          _isPaused ? l10n.resumeButton : l10n.pauseButton,
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).pushNamedAndRemoveUntil(
                            AppRoutes.home,
                            (route) => false,
                            arguments: 2,
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF003FB8),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          l10n.runDiagnosis,
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGaugeCard({
    required String title,
    required String status,
    required Color statusColor,
    required String unit,
    required String value,
    required double progress,
    required Color gaugeColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF19213D).withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            children: [
              Text(
                status,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: statusColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF19213D),
                ),
              ),
            ],
          ),
          SizedBox(
            width: 86,
            height: 86,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 82,
                  height: 82,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 6,
                    backgroundColor: const Color(0xFFF1F3F7),
                    valueColor: AlwaysStoppedAnimation<Color>(gaugeColor),
                  ),
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      unit,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: const Color(0xFF6D758F),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      value,
                      style: GoogleFonts.inter(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF19213D),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
