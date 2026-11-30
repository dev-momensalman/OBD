import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:obd_vision/core/services/app_preferences.dart';
import 'package:obd_vision/core/utils/bloc_lookup.dart';
import 'package:obd_vision/core/utils/l10n_extensions.dart';
import 'package:obd_vision/core/widgets/curved_page_header.dart';

/// Notifications Preferences Page (Figma Node 325:2609)
/// Allows user to toggle granular alerts: early warnings, diagnostic reports,
/// booking updates, quote approvals, and device status.
class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  bool _earlyWarnings = true;
  bool _diagnosticReports = true;
  bool _bookingUpdates = true;
  bool _quoteApprovals = true;
  bool _deviceStatus = false;

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  void _loadSaved() {
    final raw = slOrNull<AppPreferences>()?.savedNotificationsJson;
    if (raw == null || raw.isEmpty) return;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      _earlyWarnings = map['earlyWarnings'] as bool? ?? true;
      _diagnosticReports = map['diagnosticReports'] as bool? ?? true;
      _bookingUpdates = map['bookingUpdates'] as bool? ?? true;
      _quoteApprovals = map['quoteApprovals'] as bool? ?? true;
      _deviceStatus = map['deviceStatus'] as bool? ?? false;
    } catch (_) {}
  }

  void _persist() {
    slOrNull<AppPreferences>()?.setSavedNotificationsJson(jsonEncode({
      'earlyWarnings': _earlyWarnings,
      'diagnosticReports': _diagnosticReports,
      'bookingUpdates': _bookingUpdates,
      'quoteApprovals': _quoteApprovals,
      'deviceStatus': _deviceStatus,
    }));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          CurvedPageHeader(title: context.l10n.notifications),

          // 2. Settings Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              physics: const BouncingScrollPhysics(),
              child: Column(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFD9E2F0)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        _buildSwitchRow(
                          title: context.l10n.earlyWarningsTitle,
                          subtitle: context.l10n.earlyWarningsSub,
                          value: _earlyWarnings,
                          onChanged: (val) {
                            setState(() => _earlyWarnings = val);
                            _persist();
                          },
                        ),
                        const Divider(height: 1, color: Color(0xFFE8EEFF)),
                        _buildSwitchRow(
                          title: context.l10n.diagnosticReportsTitle,
                          subtitle: context.l10n.diagnosticReportsSub,
                          value: _diagnosticReports,
                          onChanged: (val) {
                            setState(() => _diagnosticReports = val);
                            _persist();
                          },
                        ),
                        const Divider(height: 1, color: Color(0xFFE8EEFF)),
                        _buildSwitchRow(
                          title: context.l10n.bookingUpdatesTitle,
                          subtitle: context.l10n.bookingUpdatesSub,
                          value: _bookingUpdates,
                          onChanged: (val) {
                            setState(() => _bookingUpdates = val);
                            _persist();
                          },
                        ),
                        const Divider(height: 1, color: Color(0xFFE8EEFF)),
                        _buildSwitchRow(
                          title: context.l10n.quoteApprovalsTitle,
                          subtitle: context.l10n.quoteApprovalsSub,
                          value: _quoteApprovals,
                          onChanged: (val) {
                            setState(() => _quoteApprovals = val);
                            _persist();
                          },
                        ),
                        const Divider(height: 1, color: Color(0xFFE8EEFF)),
                        _buildSwitchRow(
                          title: context.l10n.deviceStatusTitle,
                          subtitle:
                              context.l10n.deviceStatusSub,
                          value: _deviceStatus,
                          onChanged: (val) {
                            setState(() => _deviceStatus = val);
                            _persist();
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Footnote
                  Row(
                    children: [
                      const Icon(
                        Icons.shield_outlined,
                        size: 16,
                        color: Color(0xFF5B6780),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          context.l10n.criticalWarningsNote,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: const Color(0xFF5B6780),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSwitchRow({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.3,
                    color: const Color(0xFF1F2A44),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            activeTrackColor: const Color(0xFF003FB8),
            activeThumbColor: Colors.white,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
