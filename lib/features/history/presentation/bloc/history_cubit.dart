import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:obd_vision/features/diagnostics/domain/entities/diagnostic_report.dart';
import 'package:obd_vision/features/diagnostics/domain/entities/dtc_fault.dart';
import 'package:obd_vision/features/diagnostics/domain/entities/measured_evidence.dart';
import '../../domain/entities/activity_log_entity.dart';
import '../../domain/repositories/i_history_repository.dart';
import 'history_state.dart';

class HistoryCubit extends Cubit<HistoryState> {
  final IHistoryRepository _historyRepository;
  final bool Function() _isArabic;
  final List<ActivityLogEntity> _sessionLogs = [];
  String _activeFilter = 'All';

  HistoryCubit(
    this._historyRepository, {
    bool Function()? isArabic,
  })  : _isArabic = isArabic ?? _defaultIsArabic,
        super(const HistoryInitial()) {
    _sessionLogs.addAll(_historyRepository.getCachedSessionLogs());
  }

  static bool _defaultIsArabic() => false;

  Future<void> fetchHistory({String? filterCategory}) async {
    _activeFilter = filterCategory ?? 'All';
    emit(const HistoryLoading());
    final result = await _historyRepository.getDiagnosticHistory(
      filterCategory: filterCategory,
    );

    result.when(
      success: (logs) {
        final filteredSession = _filterSessionLogs(_activeFilter);
        emit(HistoryLoaded(
          logs: [...filteredSession, ...logs],
          activeFilter: _activeFilter,
        ));
      },
      error: (failure) => emit(HistoryError(failure.message)),
    );
  }

  void changeFilter(String filter) {
    fetchHistory(filterCategory: filter == 'All' ? null : filter);
  }

  static int _countMeasuredSensors(MeasuredEvidence ev) {
    var count = 0;
    if (ev.coolantTempC != null) count++;
    if (ev.batteryVoltage != null) count++;
    if (ev.engineRpm != null) count++;
    if (ev.vehicleSpeedKmH != null) count++;
    if (ev.engineLoadPercent != null) count++;
    if (ev.shortTermFuelTrimPercent != null) count++;
    if (ev.longTermFuelTrimPercent != null) count++;
    return count;
  }

  /// Records a newly completed diagnostic scan into the live history feed.
  void recordScanReport(DiagnosticReport report) {
    final arabic = _isArabic();
    final hasFaults = report.dtcs.isNotEmpty;
    final dtcSummary = report.dtcs.map((d) => d.code).join(', ');
    final score = report.vehicleHealthScore;
    final isWarning = hasFaults ||
        report.overallSeverity == DtcSeverity.warning ||
        report.overallSeverity == DtcSeverity.critical ||
        report.overallSeverity == DtcSeverity.unknown ||
        (score != null && score < 90);

    final String title;
    final String subtitle;
    if (!report.hasSufficientEvidence) {
      title = arabic ? 'بيانات حساسات غير كافية' : 'Insufficient Telemetry Scan';
      subtitle = report.diagnosisSource;
    } else if (hasFaults) {
      title = report.dtcs.first.description;
      subtitle = '$dtcSummary · ${report.diagnosisSource}';
    } else {
      title = arabic ? 'فحص شامل لحالة النظام' : 'Full System Health Scan';
      subtitle = arabic
          ? 'كافة الأنظمة تعمل بكفاءة · ${report.diagnosisSource}'
          : 'All systems nominal · ${report.diagnosisSource}';
    }

    final log = ActivityLogEntity(
      id: report.id,
      date: arabic ? 'الآن' : 'Just now',
      title: title,
      subtitle: subtitle,
      healthScore: score ?? 0,
      isWarning: isWarning,
      severity: report.overallSeverity.name.toUpperCase(),
      detectedDtcs: report.dtcs.map((d) => d.code).toList(),
      sensorsRecorded: _countMeasuredSensors(report.measuredEvidence),
    );

    _sessionLogs.removeWhere((item) => item.id == log.id);
    _sessionLogs.insert(0, log);
    _historyRepository.cacheSessionLogs(List.unmodifiable(_sessionLogs));

    if (state is HistoryLoaded) {
      final current = state as HistoryLoaded;
      final existingBase = current.logs
          .where((l) => !_sessionLogs.any((s) => s.id == l.id))
          .toList();
      emit(HistoryLoaded(
        logs: [..._filterSessionLogs(current.activeFilter), ...existingBase],
        activeFilter: current.activeFilter,
      ));
    }
  }

  void clearSession() {
    _sessionLogs.clear();
    _activeFilter = 'All';
    _historyRepository.clearCachedSessionLogs();
    emit(const HistoryInitial());
  }

  List<ActivityLogEntity> _filterSessionLogs(String filter) {
    if (filter == 'Faults') {
      return _sessionLogs.where((l) => l.isWarning).toList();
    }
    if (filter == 'Routine' || filter == 'Trips') {
      return _sessionLogs.where((l) => !l.isWarning).toList();
    }
    return List<ActivityLogEntity>.from(_sessionLogs);
  }
}
