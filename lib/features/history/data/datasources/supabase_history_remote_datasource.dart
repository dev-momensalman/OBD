import 'dart:developer' as dev;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/activity_log_model.dart';
import 'history_remote_datasource.dart';

/// Queries `DiagnosticReports` from Supabase PostgREST when authenticated,
/// falling back cleanly to local seed history if empty or unreachable.
class SupabaseHistoryRemoteDataSource implements IHistoryRemoteDataSource {
  final SupabaseClient _client;
  final IHistoryRemoteDataSource _fallback;

  SupabaseHistoryRemoteDataSource(
    this._client, {
    IHistoryRemoteDataSource? fallback,
  }) : _fallback = fallback ?? MockHistoryRemoteDataSource();

  static List<ActivityLogModel> mapRows(
    List<Map<String, dynamic>> rows, {
    String? filterCategory,
  }) {
    final models = rows.map(ActivityLogModel.fromFlexibleJson).toList();
    if (filterCategory == 'Faults') {
      return models.where((m) => m.isWarning).toList(growable: false);
    }
    if (filterCategory == 'Routine' || filterCategory == 'Trips') {
      return models.where((m) => !m.isWarning).toList(growable: false);
    }
    return models;
  }

  @override
  Future<List<ActivityLogModel>> getDiagnosticHistory({
    String? filterCategory,
  }) async {
    if (_client.auth.currentUser != null) {
      try {
        final response = await _client.from('DiagnosticReports').select();
        final rows = List<Map<String, dynamic>>.from(response);
        if (rows.isNotEmpty) {
          return mapRows(rows, filterCategory: filterCategory);
        }
      } catch (error) {
        dev.log(
          'Supabase DiagnosticReports query fell back cleanly: $error',
          name: 'SupabaseHistoryRemoteDataSource',
        );
      }
    }
    return _fallback.getDiagnosticHistory(filterCategory: filterCategory);
  }
}
