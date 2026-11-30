import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:obd_vision/core/constants/app_routes.dart';
import 'package:obd_vision/core/utils/app_actions.dart';
import 'package:obd_vision/core/utils/bloc_lookup.dart';
import 'package:obd_vision/core/utils/l10n_extensions.dart';
import 'package:obd_vision/features/diagnostics/presentation/bloc/dashboard_cubit.dart';
import 'package:obd_vision/features/diagnostics/presentation/bloc/dashboard_state.dart';
import 'package:obd_vision/features/history/domain/entities/activity_log_entity.dart';
import '../../domain/entities/diagnostic_report.dart';
import '../widgets/report_route_helpers.dart';

/// Authentic Report Causes Screen matching Figma Node 253:979
/// Displays AI-estimated root causes from [DashboardCubit] ranked by likelihood,
/// without fabricating placeholder causes when AI is offline or unavailable.
class ReportCausesPage extends StatelessWidget {
  final DiagnosticReport? reportArg;
  final ActivityLogEntity? historyLog;

  const ReportCausesPage({super.key, this.reportArg, this.historyLog});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final dashboardCubit = context.watchOrNull<DashboardCubit>();
    final isScanning = dashboardCubit?.state.scanStatus == ScanStatus.scanning;
    final report = resolveDiagnosticReport(
      context,
      reportArg: reportArg,
      historyLog: historyLog,
    );
    final isAiAvailable = report?.isAiAvailable ?? false;
    final causes = report?.rankedCauses ?? const [];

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
          l10n.reportTitle,
          style: GoogleFonts.inter(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF242424),
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined,
                color: Color(0xFF242424), size: 22),
            onPressed: () {
              final buffer = StringBuffer('${l10n.reportTitle} - ${l10n.causesTab}\n');
              for (final c in causes) {
                buffer.writeln(
                  '• ${c.cause} (${(c.probability * 100).round()}%): ${c.description}',
                );
              }
              buffer.writeln('\n${l10n.srsDisclaimer}');
              AppActions.copyText(
                context,
                buffer.toString(),
                feedback: l10n.reportCopiedMsg,
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 12),

                    // 1. Segmented Control: [Summary] | [Causes] (Figma Node 253:986)
                    ReportModeTabs(
                      activeIndex: 1,
                      routeArgument: reportArg ?? historyLog,
                    ),

                    const SizedBox(height: 20),

                    // 2. Subheader: AI Estimate Pill & Ranked text (only when online AI ran)
                    if (isAiAvailable && causes.isNotEmpty) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFA2C2FF)
                                  .withValues(alpha: 0.4),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 14,
                                  color: Color(0xFF003FB8),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  l10n.aiEstimateTitle,
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            l10n.rankedByLikelihood,
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.normal,
                              color: const Color(0xFF5B6780),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],

                    // 3. Cause Cards List or Explicit Offline/Empty Notice
                    if (causes.isNotEmpty) ...[
                      for (var i = 0; i < causes.length; i++) ...[
                        _buildCauseCard(
                          title: causes[i].cause,
                          subtitle: causes[i].description,
                          percentage:
                              (causes[i].probability * 100).round().clamp(5, 99),
                          hasTrend: i == 0,
                        ),
                        const SizedBox(height: 16),
                      ],
                    ] else ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: report != null && !isAiAvailable
                              ? const Color(0xFFFFFBEB)
                              : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: report != null && !isAiAvailable
                                ? const Color(0xFFFDE68A)
                                : const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  report != null && !isAiAvailable
                                      ? Icons.wifi_off_rounded
                                      : (report != null
                                          ? Icons.check_circle_outline_rounded
                                          : Icons.info_outline_rounded),
                                  size: 20,
                                  color: report != null && !isAiAvailable
                                      ? const Color(0xFFB45309)
                                      : const Color(0xFF003FB8),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    report == null
                                        ? l10n.noScanYetTitle
                                        : (isAiAvailable
                                            ? l10n.noFaultCausesFound
                                            : l10n.offlineAiTitle),
                                    style: GoogleFonts.inter(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF0F172A),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              report == null
                                  ? l10n.fallbackExplanation
                                  : (isAiAvailable
                                      ? l10n.noFaultCausesFound
                                      : l10n.offlineAiBody),
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                height: 1.45,
                                color: const Color(0xFF475569),
                              ),
                            ),
                            if (report != null && report.dtcs.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final dtc in report.dtcs)
                                    Chip(
                                      label: Text(
                                        '${dtc.code} · ${dtc.description}',
                                        style: GoogleFonts.inter(fontSize: 12),
                                      ),
                                      backgroundColor: Colors.white,
                                      side: const BorderSide(
                                        color: Color(0xFFE2E8F0),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                            if (report != null &&
                                !isAiAvailable &&
                                dashboardCubit != null) ...[
                              const SizedBox(height: 12),
                              ElevatedButton.icon(
                                onPressed: isScanning
                                    ? null
                                    : () => dashboardCubit.runFullDiagnosticScan(),
                                icon: isScanning
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(Icons.refresh_rounded, size: 16),
                                label: Text(l10n.retryAiButton),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFB45309),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Epistemic Disclaimer (RULES.md)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Text(
                        report?.safetyDisclaimer ?? l10n.srsDisclaimer,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          height: 1.4,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),

            // Bottom CTAs: Find service center & Done
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).pushNamedAndRemoveUntil(
                          AppRoutes.home,
                          (route) => false,
                          arguments: 1,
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
                        l10n.findServiceCenter,
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.of(context).pushNamedAndRemoveUntil(
                          AppRoutes.home,
                          (route) => false,
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF003FB8),
                        side: const BorderSide(color: Color(0xFFD2D2D2)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        l10n.doneButton,
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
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

  Widget _buildCauseCard({
    required String title,
    required String subtitle,
    required int percentage,
    required bool hasTrend,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      textDirection: detectTextDirection(title),
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF19213D),
                      ),
                    ),
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        textDirection: detectTextDirection(subtitle),
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.normal,
                          color: const Color(0xFF6D758F),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (hasTrend)
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: Color(0xFFEDE9FE),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.trending_up_rounded,
                    color: Color(0xFF7C3AED),
                    size: 18,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final totalWidth = constraints.maxWidth;
              final filledWidth = totalWidth * (percentage / 100);

              return Container(
                height: 24,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F3F7),
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(color: const Color(0xFFE1E4ED)),
                ),
                child: Stack(
                  children: [
                    Container(
                      width: filledWidth,
                      height: 24,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFFC4AAFF),
                            Color(0xFF8855FF),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(100),
                      ),
                      alignment: AlignmentDirectional.centerEnd,
                      padding: const EdgeInsetsDirectional.only(end: 10),
                      child: Text(
                        '$percentage%',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
