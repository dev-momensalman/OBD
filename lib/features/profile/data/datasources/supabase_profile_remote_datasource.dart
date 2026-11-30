import 'dart:developer' as dev;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_profile_model.dart';
import 'profile_remote_datasource.dart';

/// Supabase-backed profile datasource synchronizing with `SupabaseClient.auth`
/// (`raw_user_meta_data` via `updateUser`) and falling back cleanly offline/guest.
class SupabaseProfileRemoteDataSource implements IProfileRemoteDataSource {
  final SupabaseClient _client;
  final IProfileRemoteDataSource _fallback;

  SupabaseProfileRemoteDataSource(
    this._client, {
    IProfileRemoteDataSource? fallback,
  }) : _fallback = fallback ?? MockProfileRemoteDataSource();

  @override
  Future<UserProfileModel> getUserProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return _fallback.getUserProfile();
    }

    final metadata = user.userMetadata ?? const <String, dynamic>{};
    String? fullName = (metadata['full_name'] as String?) ??
        (metadata['name'] as String?);
    String? phone = (metadata['phone'] as String?) ?? user.phone;
    final avatarUrl = metadata['avatar_url'] as String?;

    try {
      final row = await _client
          .from('AspNetUsers')
          .select('FullName, Email, PhoneNumber')
          .eq('Id', user.id)
          .maybeSingle();
      if (row != null) {
        final cloudName = row['FullName'] as String?;
        final cloudPhone = row['PhoneNumber'] as String?;
        if (cloudName != null && cloudName.trim().isNotEmpty) {
          fullName = cloudName.trim();
        }
        if (cloudPhone != null && cloudPhone.trim().isNotEmpty) {
          phone = cloudPhone.trim();
        }
      }
    } catch (error) {
      dev.log(
        'AspNetUsers enrichment skipped: $error',
        name: 'SupabaseProfileRemoteDataSource',
      );
    }

    final resolvedName = (fullName != null && fullName.trim().isNotEmpty)
        ? fullName.trim()
        : (user.email?.split('@').first ?? 'OBD Driver');

    return UserProfileModel(
      id: user.id,
      username: (metadata['username'] as String?) ?? resolvedName,
      email: user.email ?? 'driver@obdvision.app',
      displayName: resolvedName,
      phone: phone,
      avatarUrl: avatarUrl,
      vehicleName: 'Corolla 2018',
      deviceSerial: 'OBD-II v2.4',
      preferredLanguage: 'English',
    );
  }

  @override
  Future<void> updateProfile(UserProfileModel model) async {
    await _fallback.updateProfile(model);
    final user = _client.auth.currentUser;
    if (user == null) return;

    final trimmedPhone = model.phone?.trim();
    try {
      await _client.auth.updateUser(
        UserAttributes(
          data: {
            'full_name': model.displayName,
            'username': model.username,
            if (trimmedPhone != null && trimmedPhone.isNotEmpty)
              'phone': trimmedPhone,
          },
        ),
      );
    } catch (error, stackTrace) {
      dev.log(
        'Supabase auth.updateUser failed',
        name: 'SupabaseProfileRemoteDataSource',
        error: error,
        stackTrace: stackTrace,
      );
    }

    try {
      await _client.from('AspNetUsers').update({
        'FullName': model.displayName,
        if (trimmedPhone != null && trimmedPhone.isNotEmpty)
          'PhoneNumber': trimmedPhone,
      }).eq('Id', user.id);
    } catch (error) {
      dev.log(
        'AspNetUsers update skipped: $error',
        name: 'SupabaseProfileRemoteDataSource',
      );
    }
  }
}
