import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:obd_vision/features/auth/domain/repositories/i_auth_repository.dart';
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

  ProfileCubit(
    this._profileRepository, {
    IAuthRepository? authRepository,
  })  : _authRepository = authRepository,
        super(const ProfileInitial());

  Future<void> fetchProfile() async {
    emit(const ProfileLoading());
    final result = await _profileRepository.getUserProfile();

    result.when(
      success: (profile) {
        final saved = _profileRepository.getCachedProfile();
        final base = saved ?? profile;
        final authUser = _authRepository?.currentUser;
        final activatedSerial = _profileRepository.getActivatedDeviceSerial();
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
            phone: hasSavedMatch
                ? (saved.phone ?? authUser.phone)
                : (authUser.phone ?? base.phone),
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
        : (_profileRepository.getCachedProfile() ?? _defaultProfile);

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
    await _profileRepository.cacheProfile(updated);
    emit(ProfileLoaded(updated));
  }

  void clearSession() {
    _profileRepository.clearCachedProfile();
    emit(const ProfileInitial());
  }
}
