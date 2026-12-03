import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:obd_vision/core/utils/l10n_extensions.dart';
import '../../../../core/constants/app_routes.dart';
import '../../domain/entities/diagnostic_report.dart';
import '../../domain/entities/dtc_fault.dart';

/// Completed Diagnostic Scan View (Figma Node 189:1902)
/// Step 3: Displays authentic RuleEngine findings, health score, and DTC list.
class DiagnosisStepCompleted extends StatelessWidget {
  final DiagnosticReport? report;
  final VoidCallback onRescan;

  const DiagnosisStepCompleted({
    super.key,
    this.report,
    required this.onRescan,
  });

  @override
  Widget build(BuildContext context) {
    final activeReport = report;
    final healthScore = activeReport?.vehicleHealthScore;
    final dtcs = activeReport?.dtcs ?? const <DtcFault>[];
    final severity = activeReport?.overallSeverity ?? DtcSeverity.unknown;
    final insufficientEvidence =
        activeReport != null && !activeReport.hasSufficientEvidence;
    final hasIssues = dtcs.isNotEmpty ||
        severity == DtcSeverity.critical ||
        severity == DtcSeverity.warning;

    final Color bannerBg;
    final Color bannerBorder;
    final Color badgeBg;
    final IconData badgeIcon;
    final Color scoreBorder;
    final Color scoreTextColor;
    final String bannerTitle;
    final String bannerSubtitle;

    if (activeReport != null && !activeReport.hasSufficientEvidence) {
      bannerBg = const Color(0xFFF8FAFC);
      bannerBorder = const Color(0xFFCBD5E1);
      badgeBg = const Color(0xFF64748B);
      badgeIcon = Icons.help_outline_rounded;
      scoreBorder = const Color(0xFFCBD5E1);
      scoreTextColor = const Color(0xFF475569);
      bannerTitle = context.isArabic
          ? 'بيانات الحساسات غير كافية'
          : 'Insufficient Telemetry Data';
      bannerSubtitle = activeReport.plainLanguageExplanation;
    } else if (severity == DtcSeverity.critical) {
      bannerBg = const Color(0xFFFEF2F2);
      bannerBorder = const Color(0xFFFECACA);
      badgeBg = const Color(0xFFDC2626);
      badgeIcon = Icons.error_outline_rounded;
      scoreBorder = const Color(0xFFFCA5A5);
      scoreTextColor = const Color(0xFFB91C1C);
      bannerTitle = context.l10n.issuesDetected;
      bannerSubtitle = activeReport?.safetyWarning ??
          context.l10n.faultCodesRecorded(dtcs.length);
    } else if (hasIssues) {
      bannerBg = const Color(0xFFFFFBEB);
      bannerBorder = const Color(0xFFFDE68A);
      badgeBg = const Color(0xFFF59E0B);
      badgeIcon = Icons.warning_amber_rounded;
      scoreBorder = const Color(0xFFFCD34D);
      scoreTextColor = const Color(0xFFB45309);
      bannerTitle = context.l10n.issuesDetected;
      bannerSubtitle = dtcs.isNotEmpty
          ? context.l10n.faultCodesRecorded(dtcs.length)
          : (activeReport?.safetyWarning ?? context.l10n.issuesDetected);
    } else {
      bannerBg = const Color(0xFFECFDF5);
      bannerBorder = const Color(0xFFA7F3D0);
      badgeBg = const Color(0xFF10B981);
      badgeIcon = Icons.check_rounded;
      scoreBorder = const Color(0xFF6EE7B7);
      scoreTextColor = const Color(0xFF047857);
      bannerTitle = context.l10n.vehicleSystemsHealthy;
      bannerSubtitle = context.l10n.allSensorsNominal;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Success / Warning / Unknown Header Banner
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: bannerBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: bannerBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: badgeBg,
                ),
                child: Icon(
                  badgeIcon,
                  color: Colors.white,
                  size: 30,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bannerTitle,
                      style: GoogleFonts.inter(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      bannerSubtitle,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: const Color(0xFF475569),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: scoreBorder),
                ),
                child: Text(
                  healthScore != null ? '$healthScore / 100' : '-- / 100',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: scoreTextColor,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // 2. Detected DTCs Card List or Honest Status Card
        if (dtcs.isNotEmpty) ...[
          Text(
            context.l10n.dtcCodesSectionTitle,
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 10),
          ...dtcs.map((dtc) => _buildDtcCard(dtc)),
        ] else ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                Icon(
                  insufficientEvidence
                      ? Icons.sensors_off_rounded
                      : (severity == DtcSeverity.critical
                          ? Icons.warning_amber_rounded
                          : Icons.verified_rounded),
                  color: insufficientEvidence
                      ? const Color(0xFF64748B)
                      : (severity == DtcSeverity.critical
                          ? const Color(0xFFDC2626)
                          : const Color(0xFF10B981)),
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    activeReport != null && !activeReport.hasSufficientEvidence
                        ? activeReport.diagnosisSource
                        : context.l10n.noActiveDtcsMessage,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: const Color(0xFF334155),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 24),

        // 3. Action CTAs
        SizedBox(
          height: 52,
          child: ElevatedButton(
            onPressed: () {
              Navigator.of(context).pushNamed(AppRoutes.reportSummary);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF003FB8),
              foregroundColor: Colors.white,
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Text(
              context.l10n.viewFullAiReport,
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 52,
          child: OutlinedButton(
            onPressed: () {
              Navigator.of(context).pushNamedAndRemoveUntil(
                AppRoutes.home,
                (route) => false,
                arguments: 1,
              );
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF003FB8),
              side: const BorderSide(color: Color(0xFFCBD5E1)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Text(
              context.l10n.findNearbyServiceCenter,
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: TextButton.icon(
            onPressed: onRescan,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: Text(
              context.l10n.runScanAgain,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDtcCard(DtcFault dtc) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  dtc.code,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFFB91C1C),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  dtc.severity.name.toUpperCase(),
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF92400E),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            dtc.description,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF1E293B),
            ),
          ),
        ],
      ),
    );
  }
}
