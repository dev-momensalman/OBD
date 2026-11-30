import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:obd_vision/core/services/app_preferences.dart';
import 'package:obd_vision/core/utils/app_actions.dart';
import 'package:obd_vision/core/utils/bloc_lookup.dart';
import 'package:obd_vision/core/utils/l10n_extensions.dart';
import 'package:obd_vision/core/utils/result.dart';
import 'package:obd_vision/core/widgets/curved_page_header.dart';
import 'package:obd_vision/features/diagnostics/domain/entities/ai_scenario.dart';
import 'package:obd_vision/features/diagnostics/domain/entities/ble_discovered_device.dart';
import 'package:obd_vision/features/diagnostics/domain/repositories/i_ai_diagnostic_gateway.dart';
import 'package:obd_vision/features/diagnostics/domain/repositories/i_obd_repository.dart';
import 'package:obd_vision/features/diagnostics/presentation/bloc/dashboard_cubit.dart';

/// My Device Page (Figma Node 325:2262)
/// Manages paired OBD-II hardware scanner, AI engine health, simulation scenarios,
/// re-pairing, and deactivation.
class MyDevicePage extends StatefulWidget {
  const MyDevicePage({super.key});

  @override
  State<MyDevicePage> createState() => _MyDevicePageState();
}

class _MyDevicePageState extends State<MyDevicePage> {
  bool _isPaired = true;
  bool _checkingAiHealth = false;
  AiHealthStatus? _aiHealth;
  List<AiScenario> _scenarios = const [];
  String _selectedScenarioKey = AiScenario.defaultKey;

  @override
  void initState() {
    super.initState();
    final prefs = slOrNull<AppPreferences>();
    final obdRepo = slOrNull<IObdRepository>();
    _isPaired = prefs?.devicePaired ?? true;
    _scenarios = obdRepo?.availableSimulationScenarios ?? const [];
    _selectedScenarioKey =
        obdRepo?.activeSimulationScenarioKey ??
            prefs?.simulationScenarioKey ??
            AiScenario.defaultKey;
    _refreshAiMetadata();
  }

  Future<void> _refreshAiMetadata() async {
    final gateway = slOrNull<IAiDiagnosticGateway>();
    if (gateway == null) return;
    if (mounted) {
      setState(() => _checkingAiHealth = true);
    }
    try {
      final results = await Future.wait<dynamic>([
        gateway.checkHealth(),
        gateway.getScenarios(),
      ]);
      if (!mounted) return;
      final health = results[0] as AiHealthStatus;
      final fetchedScenarios = results[1] as List<AiScenario>;
      setState(() {
        _aiHealth = health;
        if (fetchedScenarios.isNotEmpty) {
          final hasDefault = fetchedScenarios.any(
            (s) => s.key == AiScenario.defaultKey,
          );
          final defaultEntries = _scenarios.where(
            (s) => s.key == AiScenario.defaultKey,
          );
          _scenarios = hasDefault
              ? fetchedScenarios
              : [...defaultEntries, ...fetchedScenarios];
        }
        _checkingAiHealth = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _aiHealth = const AiHealthStatus(isOk: false, llmProvider: 'offline');
        _checkingAiHealth = false;
      });
    }
  }

  String _activeScenarioTitle(BuildContext context) {
    final arabic = context.isArabic;
    for (final s in _scenarios) {
      if (s.key == _selectedScenarioKey) {
        return s.localizedTitle(arabic: arabic);
      }
    }
    return _selectedScenarioKey;
  }

  Future<void> _showScenarioPicker(BuildContext context) async {
    final l10n = context.l10n;
    final arabic = context.isArabic;
    final dashboard = context.readOrNull<DashboardCubit>();
    final options = _scenarios.isNotEmpty
        ? _scenarios
        : (dashboard?.availableSimulationScenarios ??
            slOrNull<IObdRepository>()?.availableSimulationScenarios ??
            const <AiScenario>[]);
    final chosen = await showModalBottomSheet<AiScenario>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        builder: (_, scrollController) => Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.selectScenarioTitle,
                      style: GoogleFonts.inter(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFFE2E8F0)),
            Expanded(
              child: ListView.separated(
                controller: scrollController,
                itemCount: options.length,
                separatorBuilder: (_, __) =>
                    const Divider(height: 1, color: Color(0xFFF1F5F9)),
                itemBuilder: (_, index) {
                  final scenario = options[index];
                  final isSelected = scenario.key == _selectedScenarioKey;
                  return ListTile(
                    title: Text(
                      scenario.localizedTitle(arabic: arabic),
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.w500,
                        color: isSelected
                            ? const Color(0xFF003FB8)
                            : const Color(0xFF1F2A44),
                      ),
                    ),
                    subtitle: Text(
                      scenario.key,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                    trailing: isSelected
                        ? const Icon(
                            Icons.check_circle_rounded,
                            color: Color(0xFF003FB8),
                          )
                        : null,
                    onTap: () => Navigator.of(sheetCtx).pop(scenario),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
    if (chosen == null) return;
    if (dashboard != null) {
      dashboard.setSimulationScenario(chosen.key);
    } else {
      slOrNull<IObdRepository>()?.setSimulationScenario(chosen.key);
    }
    await slOrNull<AppPreferences>()?.setSimulationScenarioKey(chosen.key);
    if (!context.mounted) return;
    setState(() => _selectedScenarioKey = chosen.key);
    final label = chosen.localizedTitle(arabic: arabic);
    AppActions.showSnack(context, l10n.scenarioAppliedMsg(label));
  }

  Future<void> _scanAndConnectEsp32(BuildContext context) async {
    final l10n = context.l10n;
    final dashboard = context.readOrNull<DashboardCubit>();
    final obdRepo = slOrNull<IObdRepository>();
    if (dashboard == null && obdRepo == null) {
      AppActions.showSnack(context, l10n.noBleAdaptersFound, isError: true);
      return;
    }

    AppActions.showSnack(context, l10n.scanningBleTitle);
    try {
      final scanResult = dashboard != null
          ? await dashboard.scanForBleAdapters()
          : await obdRepo!.scanForBleAdapters();
      if (!context.mounted) return;
      final devices = switch (scanResult) {
        Success(data: final list) => list,
        Err(error: final failure) => () {
            AppActions.showSnack(context, failure.message, isError: true);
            return <BleDiscoveredDevice>[];
          }(),
      };
      if (devices.isEmpty) {
        if (scanResult is Success) {
          AppActions.showSnack(context, l10n.noBleAdaptersFound, isError: true);
        }
        return;
      }

      final chosen = await showModalBottomSheet<BleDiscoveredDevice>(
        context: context,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (sheetCtx) => ListView.separated(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 16),
          itemCount: devices.length,
          separatorBuilder: (_, __) =>
              const Divider(height: 1, color: Color(0xFFF1F5F9)),
          itemBuilder: (_, idx) {
            final d = devices[idx];
            return ListTile(
              leading: const Icon(
                Icons.bluetooth_rounded,
                color: Color(0xFF003FB8),
              ),
              title: Text(d.name),
              subtitle: Text('${d.id} · RSSI ${d.rssi} dBm'),
              onTap: () => Navigator.of(sheetCtx).pop(d),
            );
          },
        ),
      );
      if (chosen == null || !context.mounted) return;
      if (dashboard != null) {
        final ok = await dashboard.connectToBleDevice(chosen.id);
        if (!context.mounted) return;
        if (ok) {
          await slOrNull<AppPreferences>()?.setDevicePaired(true);
          if (!context.mounted) return;
          setState(() => _isPaired = true);
          AppActions.showSnack(context, l10n.connectedEsp32Msg);
        } else {
          AppActions.showSnack(
            context,
            dashboard.state.errorMessage ?? l10n.noBleAdaptersFound,
            isError: true,
          );
        }
      } else {
        obdRepo!.setPreferredBleDeviceId(chosen.id);
        final res = await obdRepo.toggleConnection(usePhysicalBle: true);
        if (!context.mounted) return;
        switch (res) {
          case Success():
            await slOrNull<AppPreferences>()?.setDevicePaired(true);
            if (!context.mounted) return;
            setState(() => _isPaired = true);
            AppActions.showSnack(context, l10n.connectedEsp32Msg);
          case Err(error: final failure):
            AppActions.showSnack(context, failure.message, isError: true);
        }
      }
    } catch (e) {
      if (!context.mounted) return;
      AppActions.showSnack(context, e.toString(), isError: true);
    }
  }

  String _activeVehicleName(BuildContext context) {
    return watchActiveVehicleName(context);
  }

  String _activeSerial() {
    final s = slOrNull<AppPreferences>()?.activatedSerial;
    if (s != null && s.isNotEmpty) return s;
    return '••••-••••-A7F2';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          CurvedPageHeader(title: context.l10n.myDeviceTitle),

          // 2. Main Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              physics: const BouncingScrollPhysics(),
              child: Column(
                children: [
                  // Section - Device Overview Card
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFD9E2F0)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // Header Row (Icon + Name + Connected Tag)
                        Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.settings_input_composite_rounded,
                                color: Color(0xFF003FB8),
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'OBD-A7F2',
                                    style: GoogleFonts.inter(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF1F2A44),
                                    ),
                                  ),
                                  Text(
                                    'Bluetooth LE 5.2',
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      color: const Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: _isPaired
                                    ? const Color(0xFFE6F6EE)
                                    : const Color(0xFFFEE2E2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: _isPaired
                                          ? const Color(0xFF1FC16B)
                                          : const Color(0xFFDC2626),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    _isPaired
                                        ? context.l10n.deviceConnectedStatus
                                        : context.l10n.deviceDeactivatedMsg,
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: _isPaired
                                          ? const Color(0xFF1FC16B)
                                          : const Color(0xFFDC2626),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Divider(
                            color: Color(0xFFF1F5F9),
                            height: 1,
                          ),
                        ),

                        // Specifications List
                        _buildSpecRow(context.l10n.serialLabel, _activeSerial()),
                        const SizedBox(height: 12),
                        _buildSpecRow(context.l10n.firmwareLabel, 'v2.4.1'),
                        const SizedBox(height: 12),
                        _buildSpecRow(context.l10n.lastConnectedLabel, 'Today, 9:12 AM'),
                        const SizedBox(height: 12),
                        _buildSpecRow(
                          context.l10n.linkedVehicleLabel,
                          _activeVehicleName(context),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Section - Action Rows
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFD9E2F0)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        _buildActionRow(
                          icon: Icons.bluetooth_searching_rounded,
                          title: context.l10n.rePairDevice,
                          onTap: () {
                            setState(() => _isPaired = true);
                            slOrNull<AppPreferences>()?.setDevicePaired(true);
                            AppActions.showSnack(
                              context,
                              context.l10n.devicePairedMsg,
                            );
                          },
                        ),
                        const Divider(
                          color: Color(0xFFF1F5F9),
                          height: 1,
                        ),
                        _buildActionRow(
                          icon: Icons.system_update_alt_rounded,
                          title: context.l10n.checkForUpdates,
                          badge: Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Color(0xFFD00416),
                              shape: BoxShape.circle,
                            ),
                          ),
                          onTap: () {
                            showDialog<void>(
                              context: context,
                              builder: (dlgCtx) => AlertDialog(
                                title: Text(context.l10n.firmwareUpToDateTitle),
                                content: Text(context.l10n.firmwareUpToDateBody),
                                actions: [
                                  ElevatedButton(
                                    onPressed: () => Navigator.of(dlgCtx).pop(),
                                    child: Text(context.l10n.closeButton),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Section - AI Engine Health & Simulation Scenario Card
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFD9E2F0)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  context.l10n.aiEngineSectionTitle,
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF002264),
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap: _checkingAiHealth
                                    ? null
                                    : _refreshAiMetadata,
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: (_aiHealth?.isOk == true)
                                        ? const Color(0xFFE6F6EE)
                                        : const Color(0xFFF1F5F9),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (_checkingAiHealth)
                                        const SizedBox(
                                          width: 10,
                                          height: 10,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 1.5,
                                          ),
                                        )
                                      else
                                        Icon(
                                          Icons.circle,
                                          size: 8,
                                          color: (_aiHealth?.isOk == true)
                                              ? const Color(0xFF1FC16B)
                                              : const Color(0xFF94A3B8),
                                        ),
                                      const SizedBox(width: 6),
                                      Text(
                                        (_aiHealth?.isOk == true)
                                            ? '${context.l10n.aiEngineOnlineStatus} (${_aiHealth!.llmProvider})'
                                            : context.l10n.aiEngineOfflineStatus,
                                        style: GoogleFonts.inter(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: (_aiHealth?.isOk == true)
                                              ? const Color(0xFF15803D)
                                              : const Color(0xFF64748B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Divider(color: Color(0xFFF1F5F9), height: 1),
                        _buildActionRow(
                          icon: Icons.tune_rounded,
                          title:
                              '${context.l10n.simulationScenarioLabel}: ${_activeScenarioTitle(context)}',
                          onTap: () => _showScenarioPicker(context),
                        ),
                        const Divider(color: Color(0xFFF1F5F9), height: 1),
                        Builder(
                          builder: (ctx) {
                            final isSimulated =
                                ctx.watchOrNull<DashboardCubit>()?.state.isSimulatedMode ??
                                    true;
                            return _buildActionRow(
                              icon: isSimulated
                                  ? Icons.memory_rounded
                                  : Icons.bluetooth_connected_rounded,
                              title:
                                  '${ctx.l10n.connectionModeLabel}: ${isSimulated ? ctx.l10n.modeSimulatorLabel : ctx.l10n.modePhysicalBleLabel}',
                              onTap: () async {
                                final l10n = ctx.l10n;
                                final cubit = ctx.readOrNull<DashboardCubit>();
                                if (isSimulated) {
                                  await _scanAndConnectEsp32(ctx);
                                } else if (cubit != null) {
                                  await cubit.toggleConnectionMode(
                                    usePhysicalBle: false,
                                  );
                                  if (!ctx.mounted) return;
                                  AppActions.showSnack(
                                    ctx,
                                    l10n.switchedToSimulatorMsg,
                                  );
                                }
                              },
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 36),

                  // Destructive Action: Deactivate device
                  Center(
                    child: TextButton.icon(
                      onPressed: () {
                        setState(() => _isPaired = false);
                        slOrNull<AppPreferences>()?.setDevicePaired(false);
                        AppActions.showSnack(
                          context,
                          context.l10n.deviceDeactivatedMsg,
                          isError: true,
                        );
                      },
                      icon: const Icon(
                        Icons.link_off_rounded,
                        color: Color(0xFFC62828),
                        size: 20,
                      ),
                      label: Text(
                        context.l10n.deactivateDevice,
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFFC62828),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpecRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 13,
            color: const Color(0xFF003FB8),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF1F2A44),
          ),
        ),
      ],
    );
  }

  Widget _buildActionRow({
    required IconData icon,
    required String title,
    Widget? badge,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: const Color(0xFF003FB8), size: 18),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF1F2A44),
                ),
              ),
            ),
            if (badge != null) ...[
              badge,
              const SizedBox(width: 8),
            ],
            const RtlForwardChevron(
              color: Color(0xFF94A3B8),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
