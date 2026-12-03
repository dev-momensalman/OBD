import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:obd_vision/core/constants/app_routes.dart';
import 'package:obd_vision/core/utils/bloc_lookup.dart';
import 'package:obd_vision/core/utils/l10n_extensions.dart';
import 'package:obd_vision/features/diagnostics/domain/entities/diagnostic_report.dart';
import 'package:obd_vision/features/diagnostics/domain/entities/dtc_fault.dart';
import 'package:obd_vision/features/diagnostics/domain/entities/measured_evidence.dart';
import 'package:obd_vision/features/diagnostics/presentation/bloc/dashboard_cubit.dart';
import 'package:obd_vision/features/history/domain/entities/activity_log_entity.dart';

/// Resolves the report to display from navigation arguments, a tapped history log,
/// or the live [DashboardCubit] state.
DiagnosticReport? resolveDiagnosticReport(
  BuildContext context, {
  DiagnosticReport? reportArg,
  ActivityLogEntity? historyLog,
}) {
  final liveReport = context.watchOrNull<DashboardCubit>()?.state.latestReport;
  if (reportArg != null) {
    if (liveReport != null && liveReport.timestamp.isAfter(reportArg.timestamp)) {
      return liveReport;
    }
    return reportArg;
  }
  if (historyLog != null) {
    final sevUpper = historyLog.severity.toUpperCase();
    final severity = switch (sevUpper) {
      'CRITICAL' => DtcSeverity.critical,
      'WARNING' => DtcSeverity.warning,
      'UNKNOWN' => DtcSeverity.unknown,
      _ => historyLog.isWarning ? DtcSeverity.warning : DtcSeverity.healthy,
    };
    return DiagnosticReport(
      id: historyLog.id,
      timestamp: DateTime.now(),
      dtcs: historyLog.detectedDtcs
          .map(
            (code) => DtcFault(
              code: code,
              description: historyLog.title,
              system: 'Powertrain',
              severity: severity,
            ),
          )
          .toList(),
      measuredEvidence: MeasuredEvidence(
        detectedDtcs: historyLog.detectedDtcs,
        measuredAt: DateTime.now(),
      ),
      overallSeverity: severity,
      vehicleHealthScore:
          historyLog.healthScore > 0 ? historyLog.healthScore : null,
      plainLanguageExplanation: historyLog.subtitle,
      rankedCauses: const [],
      recommendedNextAction: historyLog.title,
      hasSufficientEvidence: severity != DtcSeverity.unknown,
    );
  }
  return liveReport;
}

/// Shared segmented control switching between Summary and Causes views.
class ReportModeTabs extends StatelessWidget {
  final int activeIndex;
  final Object? routeArgument;

  const ReportModeTabs({
    super.key,
    required this.activeIndex,
    this.routeArgument,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEDE9FE),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        children: [
          _ReportTabButton(
            label: l10n.summaryTab,
            isSelected: activeIndex == 0,
            onTap: activeIndex == 0
                ? null
                : () => Navigator.of(context).pushReplacementNamed(
                      AppRoutes.reportSummary,
                      arguments: routeArgument,
                    ),
          ),
          _ReportTabButton(
            label: l10n.causesTab,
            isSelected: activeIndex == 1,
            onTap: activeIndex == 1
                ? null
                : () => Navigator.of(context).pushReplacementNamed(
                      AppRoutes.reportCauses,
                      arguments: routeArgument,
                    ),
          ),
        ],
      ),
    );
  }
}

class _ReportTabButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback? onTap;

  const _ReportTabButton({
    required this.label,
    required this.isSelected,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final pill = Container(
      decoration: BoxDecoration(
        color: isSelected ? const Color(0xFF7C3AED) : Colors.transparent,
        borderRadius: BorderRadius.circular(100),
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: isSelected ? Colors.white : const Color(0xFF6B21A8),
        ),
      ),
    );
    return Expanded(
      child: onTap == null ? pill : GestureDetector(onTap: onTap, child: pill),
    );
  }
}
