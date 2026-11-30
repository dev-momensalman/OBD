import '../../domain/entities/user_profile_entity.dart';

class UserProfileModel extends UserProfileEntity {
  const UserProfileModel({
    required super.id,
    required super.username,
    required super.email,
    required super.displayName,
    super.phone,
    super.avatarUrl,
    required super.vehicleName,
    required super.deviceSerial,
    super.preferredLanguage,
  });

  factory UserProfileModel.fromEntity(UserProfileEntity entity) {
    return UserProfileModel(
      id: entity.id,
      username: entity.username,
      email: entity.email,
      displayName: entity.displayName,
      phone: entity.phone,
      avatarUrl: entity.avatarUrl,
      vehicleName: entity.vehicleName,
      deviceSerial: entity.deviceSerial,
      preferredLanguage: entity.preferredLanguage,
    );
  }

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    return UserProfileModel(
      id: json['id'] as String? ?? json['Id'] as String? ?? '',
      username: json['username'] as String? ?? 'obd_driver',
      email: json['email'] as String? ??
          json['Email'] as String? ??
          'driver@obdvision.app',
      displayName: json['display_name'] as String? ??
          json['displayName'] as String? ??
          json['FullName'] as String? ??
          'OBD Driver',
      phone: json['phone'] as String? ?? json['PhoneNumber'] as String?,
      avatarUrl:
          json['avatar_url'] as String? ?? json['avatarUrl'] as String?,
      vehicleName: json['vehicle_name'] as String? ??
          json['vehicleName'] as String? ??
          'Corolla 2018',
      deviceSerial: json['device_serial'] as String? ??
          json['deviceSerial'] as String? ??
          'OBD-II v2.4',
      preferredLanguage: json['preferred_language'] as String? ?? 'English',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'email': email,
      'display_name': displayName,
      'phone': phone,
      'avatar_url': avatarUrl,
      'vehicle_name': vehicleName,
      'device_serial': deviceSerial,
      'preferred_language': preferredLanguage,
    };
  }
}
