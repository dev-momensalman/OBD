import 'package:equatable/equatable.dart';

class UserProfileEntity extends Equatable {
  final String id;
  final String username;
  final String email;
  final String displayName;
  final String? phone;
  final String? avatarUrl;
  final String vehicleName;
  final String deviceSerial;
  final String preferredLanguage;

  const UserProfileEntity({
    required this.id,
    required this.username,
    required this.email,
    required this.displayName,
    this.phone,
    this.avatarUrl,
    required this.vehicleName,
    required this.deviceSerial,
    this.preferredLanguage = 'English',
  });

  UserProfileEntity copyWith({
    String? id,
    String? username,
    String? email,
    String? displayName,
    String? phone,
    String? avatarUrl,
    String? vehicleName,
    String? deviceSerial,
    String? preferredLanguage,
  }) {
    return UserProfileEntity(
      id: id ?? this.id,
      username: username ?? this.username,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      phone: phone ?? this.phone,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      vehicleName: vehicleName ?? this.vehicleName,
      deviceSerial: deviceSerial ?? this.deviceSerial,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
    );
  }

  @override
  List<Object?> get props => [
        id,
        username,
        email,
        displayName,
        phone,
        avatarUrl,
        vehicleName,
        deviceSerial,
        preferredLanguage,
      ];
}
