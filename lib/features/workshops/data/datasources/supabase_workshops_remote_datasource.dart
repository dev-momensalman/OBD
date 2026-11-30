import 'dart:developer' as dev;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/service_center_model.dart';
import 'workshops_remote_datasource.dart';

/// Queries `ServiceCenters` on Supabase PostgREST when available, falling back
/// cleanly to seeded demo workshops if empty or unreachable under RLS/offline.
class SupabaseWorkshopsRemoteDataSource implements IWorkshopsRemoteDataSource {
  final SupabaseClient _client;
  final IWorkshopsRemoteDataSource _fallback;

  SupabaseWorkshopsRemoteDataSource(
    this._client, {
    IWorkshopsRemoteDataSource? fallback,
  }) : _fallback = fallback ?? MockWorkshopsRemoteDataSource();

  static List<ServiceCenterModel> mapRows(
    List<Map<String, dynamic>> rows, {
    String? query,
  }) {
    final mapped = rows.map(ServiceCenterModel.fromFlexibleJson).toList();
    if (query != null && query.trim().isNotEmpty) {
      final needle = query.trim().toLowerCase();
      return mapped
          .where((center) => center.name.toLowerCase().contains(needle))
          .toList(growable: false);
    }
    return mapped;
  }

  @override
  Future<List<ServiceCenterModel>> getServiceCenters({String? query}) async {
    try {
      final response = await _client.from('ServiceCenters').select();
      final rows = List<Map<String, dynamic>>.from(response);
      if (rows.isNotEmpty) {
        return mapRows(rows, query: query);
      }
    } catch (error) {
      dev.log(
        'Supabase ServiceCenters query fell back to seed catalog: $error',
        name: 'SupabaseWorkshopsRemoteDataSource',
      );
    }
    return _fallback.getServiceCenters(query: query);
  }
}
