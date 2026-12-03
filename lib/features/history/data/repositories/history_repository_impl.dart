import 'dart:convert';
import 'dart:developer' as dev;
import 'package:obd_vision/core/errors/failures.dart';
import 'package:obd_vision/core/services/app_preferences.dart';
import 'package:obd_vision/core/utils/result.dart';
import '../../domain/entities/activity_log_entity.dart';
import '../../domain/repositories/i_history_repository.dart';
import '../datasources/history_remote_datasource.dart';
import '../models/activity_log_model.dart';

class HistoryRepositoryImpl implements IHistoryRepository {
  final IHistoryRemoteDataSource _remoteDataSource;
  final AppPreferences? _preferences;

  const HistoryRepositoryImpl(
    this._remoteDataSource, {
    AppPreferences? preferences,
  }) : _preferences = preferences;

  @override
  Future<Result<List<ActivityLogEntity>, Failure>> getDiagnosticHistory({
    String? filterCategory,
  }) async {
    try {
      final models = await _remoteDataSource.getDiagnosticHistory(
        filterCategory: filterCategory,
      );
      return Success(List<ActivityLogEntity>.unmodifiable(models));
    } catch (e) {
      return Err(ServerFailure('Failed to fetch diagnostic history: $e'));
    }
  }

  @override
  List<ActivityLogEntity> getCachedSessionLogs() {
    final raw = _preferences?.savedHistoryLogsJson;
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(ActivityLogModel.fromJson)
          .toList();
    } catch (error, stackTrace) {
      dev.log(
        'Failed to decode saved history logs',
        name: 'HistoryRepositoryImpl',
        error: error,
        stackTrace: stackTrace,
      );
      return const [];
    }
  }

  @override
  Future<void> cacheSessionLogs(List<ActivityLogEntity> logs) async {
    final prefs = _preferences;
    if (prefs == null) return;
    final serialized = logs
        .take(30)
        .map((log) => ActivityLogModel.fromEntity(log).toJson())
        .toList();
    await prefs.setSavedHistoryLogsJson(jsonEncode(serialized));
  }

  @override
  Future<void> clearCachedSessionLogs() async {
    await _preferences?.setSavedHistoryLogsJson(null);
  }
}
