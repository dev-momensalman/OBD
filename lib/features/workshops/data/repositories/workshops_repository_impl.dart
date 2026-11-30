import 'package:obd_vision/core/errors/failures.dart';
import 'package:obd_vision/core/utils/result.dart';
import '../../domain/entities/service_center_entity.dart';
import '../../domain/repositories/i_workshops_repository.dart';
import '../datasources/workshops_remote_datasource.dart';

class WorkshopsRepositoryImpl implements IWorkshopsRepository {
  final IWorkshopsRemoteDataSource _remoteDataSource;

  const WorkshopsRepositoryImpl(this._remoteDataSource);

  @override
  Future<Result<List<ServiceCenterEntity>, Failure>> getServiceCenters({
    String? query,
  }) async {
    try {
      final models = await _remoteDataSource.getServiceCenters(query: query);
      return Success(List<ServiceCenterEntity>.unmodifiable(models));
    } catch (e) {
      return Err(ServerFailure('Failed to fetch service centers: $e'));
    }
  }
}
