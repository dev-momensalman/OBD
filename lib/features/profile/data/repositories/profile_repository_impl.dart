import 'package:obd_vision/core/errors/failures.dart';
import 'package:obd_vision/core/utils/result.dart';
import '../../domain/entities/user_profile_entity.dart';
import '../../domain/repositories/i_profile_repository.dart';
import '../datasources/profile_remote_datasource.dart';
import '../models/user_profile_model.dart';

class ProfileRepositoryImpl implements IProfileRepository {
  final IProfileRemoteDataSource _remoteDataSource;

  const ProfileRepositoryImpl(this._remoteDataSource);

  @override
  Future<Result<UserProfileEntity, Failure>> getUserProfile() async {
    try {
      final model = await _remoteDataSource.getUserProfile();
      return Success(model);
    } catch (e) {
      return Err(ServerFailure('Failed to load user profile: $e'));
    }
  }

  @override
  Future<Result<void, Failure>> updateProfile(UserProfileEntity profile) async {
    try {
      await _remoteDataSource.updateProfile(
        UserProfileModel.fromEntity(profile),
      );
      return const Success(null);
    } catch (e) {
      return Err(ServerFailure('Failed to update user profile: $e'));
    }
  }
}
