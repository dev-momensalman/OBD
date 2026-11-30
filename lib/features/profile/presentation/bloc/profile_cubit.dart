import 'dart:convert';
import 'dart:developer' as dev;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:obd_vision/core/services/app_preferences.dart';
import 'package:obd_vision/features/auth/domain/repositories/i_auth_repository.dart';
import '../../data/models/user_profile_model.dart';
import '../../domain/entities/user_profile_entity.dart';
import '../../domain/repositories/i_profile_repository.dart';
import 'profile_state.dart';

class ProfileCubit extends Cubit<ProfileState> {
  static const UserProfileEntity _defaultProfile = UserProfileEntity(
    id: 'usr_demo_01',
    username: 'obd_driver',
    email: 'driver@obdvision.app',
    displayName: 'OBD Driver',
    vehicleName: 'Corolla 2018',
    deviceSerial: 'OBD-II v2.4',
    preferredLanguage: 'English',
  );

  final IProfileRepository _profileRepository;
  final IAuthRepository? _authRepository;
  final AppPreferences? _preferences;

  ProfileCubit(
    this._profileRepository, {
    IAuthRepository? authRepository,
    AppPreferences? preferences,
  })  : _authRepository = authRepository,
        _preferences = preferences,
        super(const ProfileInitial());

  UserProfileEntity? _readSavedProfile() {
    final raw = _preferences?.savedProfileJson;
    if (raw == null || raw.isEmpty) return null;
    try {
      return UserProfileModel.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (error, stackTrace) {
      dev.log(
        'Failed to decode saved profile',
        name: 'ProfileCubit',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  Future<void> _saveProfileLocally(UserProfileEntity profile) async {
    if (_preferences == null) return;
    final encoded = jsonEncode(UserProfileModel.fromEntity(profile).toJson());
    await _preferences.setSavedProfileJson(encoded);
  }

  Future<void> fetchProfile() async {
    emit(const ProfileLoading());
    final result = await _profileRepository.getUserProfile();

    result.when(
      success: (profile) {
        final saved = _readSavedProfile();
        final base = saved ?? profile;
        final authUser = _authRepository?.currentUser;
        final activatedSerial = _preferences?.activatedSerial;
        final effectiveSerial =
            (activatedSerial != null && activatedSerial.isNotEmpty)
                ? activatedSerial
                : base.deviceSerial;

        if (authUser != null) {
          final hasSavedMatch = saved != null && saved.id == authUser.id;
          final authName = authUser.displayName?.isNotEmpty == true
              ? authUser.displayName!
              : null;
          emit(ProfileLoaded(base.copyWith(
            id: authUser.id,
            username: hasSavedMatch ? saved.username : (authName ?? base.username),
            email: authUser.email.isNotEmpty ? authUser.email : base.email,
            displayName:
                hasSavedMatch ? saved.displayName : (authName ?? base.displayName),
            phone: hasSavedMatch ? (saved.phone ?? authUser.phone) : (authUser.phone ?? base.phone),
            avatarUrl: authUser.photoUrl ?? base.avatarUrl,
            deviceSerial: effectiveSerial,
          )));
        } else {
          emit(ProfileLoaded(base.copyWith(deviceSerial: effectiveSerial)));
        }
      },
      error: (failure) => emit(ProfileError(failure.message)),
    );
  }

  Future<void> updateProfile({
    required String firstName,
    required String lastName,
    required String email,
    String? phone,
  }) async {
    final fullName = '$firstName $lastName'.trim();
    final current = state is ProfileLoaded
        ? (state as ProfileLoaded).profile
        : (_readSavedProfile() ?? _defaultProfile);

    final trimmedPhone = phone?.trim();
    final updated = current.copyWith(
      username: fullName.isEmpty ? current.username : fullName,
      email: email.trim().isEmpty ? current.email : email.trim(),
      displayName: fullName.isEmpty ? current.displayName : fullName,
      phone: (trimmedPhone != null && trimmedPhone.isNotEmpty)
          ? trimmedPhone
          : current.phone,
    );

    await _profileRepository.updateProfile(updated);
    await _saveProfileLocally(updated);
    emit(ProfileLoaded(updated));
  }

  void clearSession() {
    _preferences?.setSavedProfileJson(null);
    emit(const ProfileInitial());
  }
}
