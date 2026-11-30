import '../models/user_profile_model.dart';

abstract class IProfileRemoteDataSource {
  Future<UserProfileModel> getUserProfile();
  Future<void> updateProfile(UserProfileModel model);
}

class MockProfileRemoteDataSource implements IProfileRemoteDataSource {
  UserProfileModel _profile = const UserProfileModel(
    id: 'usr_demo_01',
    username: 'obd_driver',
    email: 'driver@obdvision.app',
    displayName: 'OBD Driver',
    vehicleName: 'Corolla 2018',
    deviceSerial: 'OBD-II v2.4',
    preferredLanguage: 'English',
  );

  @override
  Future<UserProfileModel> getUserProfile() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return _profile;
  }

  @override
  Future<void> updateProfile(UserProfileModel model) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    _profile = model;
  }
}
