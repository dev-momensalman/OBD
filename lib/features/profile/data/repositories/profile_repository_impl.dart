import 'dart:convert';
import 'dart:developer' as dev;
import 'package:obd_vision/core/errors/failures.dart';
import 'package:obd_vision/core/services/app_preferences.dart';
import 'package:obd_vision/core/utils/result.dart';
import '../../domain/entities/user_profile_entity.dart';
import '../../domain/repositories/i_profile_repository.dart';
import '../datasources/profile_remote_datasource.dart';
import '../models/user_profile_model.dart';

class ProfileRepositoryImpl implements IProfileRepository {
  final IProfileRemoteDataSource _remoteDataSource;
  final AppPreferences? _preferences;

  const ProfileRepositoryImpl(
    this._remoteDataSource, {
    AppPreferences? preferences,
  }) : _preferences = preferences;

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

  @override
  UserProfileEntity? getCachedProfile() {
    final raw = _preferences?.savedProfileJson;
    if (raw == null || raw.isEmpty) return null;
    try {
      return UserProfileModel.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (error, stackTrace) {
      dev.log(
        'Failed to decode saved profile',
        name: 'ProfileRepositoryImpl',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  @override
  Future<void> cacheProfile(UserProfileEntity profile) async {
    final prefs = _preferences;
    if (prefs == null) return;
    final encoded = jsonEncode(UserProfileModel.fromEntity(profile).toJson());
    await prefs.setSavedProfileJson(encoded);
  }

  @override
  Future<void> clearCachedProfile() async {
    await _preferences?.setSavedProfileJson(null);
  }

  @override
  String? getActivatedDeviceSerial() => _preferences?.activatedSerial;
}
