import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:obd_vision/features/history/data/datasources/supabase_history_remote_datasource.dart';
import 'package:obd_vision/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:obd_vision/features/profile/data/datasources/supabase_profile_remote_datasource.dart';
import 'package:obd_vision/features/profile/data/models/user_profile_model.dart';
import 'package:obd_vision/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:obd_vision/features/profile/presentation/bloc/profile_cubit.dart';
import 'package:obd_vision/features/profile/presentation/bloc/profile_state.dart';
import 'package:obd_vision/features/workshops/data/datasources/supabase_workshops_remote_datasource.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient {}

class _MockGoTrueClient extends Mock implements GoTrueClient {}

void main() {
  group('Supabase Sync DataSources & Profile Phone Support', () {
    test('UserProfileModel preserves phone across JSON serialization', () {
      const model = UserProfileModel(
        id: 'u1',
        username: 'Momen',
        email: 'm@obd.app',
        displayName: 'Momen Salman',
        phone: '+201001234567',
        vehicleName: 'Corolla 2018',
        deviceSerial: 'OBD-A7F2',
      );

      final roundTrip = UserProfileModel.fromJson(model.toJson());
      expect(roundTrip.phone, '+201001234567');
      expect(roundTrip.displayName, 'Momen Salman');
    });

    test('ProfileCubit.updateProfile stores phone into loaded state and repo', () async {
      final mockRepo = ProfileRepositoryImpl(MockProfileRemoteDataSource());
      final cubit = ProfileCubit(mockRepo);
      addTearDown(cubit.close);

      await cubit.fetchProfile();
      await cubit.updateProfile(
        firstName: 'Momen',
        lastName: 'Salman',
        email: 'momen@obd.app',
        phone: '+201009998877',
      );

      expect(cubit.state, isA<ProfileLoaded>());
      final loaded = cubit.state as ProfileLoaded;
      expect(loaded.profile.displayName, 'Momen Salman');
      expect(loaded.profile.phone, '+201009998877');
    });

    test('SupabaseProfileRemoteDataSource delegates safely when currentUser is null', () async {
      final client = _MockSupabaseClient();
      final auth = _MockGoTrueClient();
      when(() => client.auth).thenReturn(auth);
      when(() => auth.currentUser).thenReturn(null);

      final ds = SupabaseProfileRemoteDataSource(client);
      final profile = await ds.getUserProfile();
      expect(profile.id, 'usr_demo_01');
    });

    test('SupabaseWorkshopsRemoteDataSource maps PascalCase cloud rows and filters query', () {
      final rows = [
        {
          'Id': 'uuid-1',
          'Name': 'Cairo Turbo Service',
          'Distance': '2.1 km',
          'Rating': 4.8,
          'ReviewsCount': 120,
          'WorkingHours': 'Open 9AM - 9PM',
          'IsOpen': true,
          'Tags': ['Engine', 'OBD'],
          'Address': 'Nasr City, Cairo',
          'PhoneNumber': '+20100000111',
        },
        {
          'Id': 'uuid-2',
          'Name': 'Giza EV Lab',
          'Distance': '5.4 km',
          'Rating': 4.4,
          'ReviewsCount': 40,
          'WorkingHours': 'Closed',
          'IsOpen': false,
        },
      ];

      final filtered = SupabaseWorkshopsRemoteDataSource.mapRows(
        rows,
        query: 'turbo',
      );
      expect(filtered.length, 1);
      expect(filtered.first.id, 'uuid-1');
      expect(filtered.first.name, 'Cairo Turbo Service');
      expect(filtered.first.phoneNumber, '+20100000111');
    });

    test('SupabaseHistoryRemoteDataSource maps PascalCase diagnostic logs and category filter', () {
      final rows = [
        {
          'Id': 'rep-1',
          'CreatedAt': '2026-11-30T10:00:00Z',
          'Title': 'P0301 Misfire',
          'Summary': 'Detected cylinder misfire',
          'HealthScore': 72,
          'OverallSeverity': 'Warning',
          'DtcCodes': ['P0301'],
        },
        {
          'Id': 'rep-2',
          'CreatedAt': '2026-11-29T10:00:00Z',
          'Title': 'Routine Check',
          'Summary': 'Healthy engine',
          'HealthScore': 99,
          'OverallSeverity': 'Normal',
        },
      ];

      final faults = SupabaseHistoryRemoteDataSource.mapRows(
        rows,
        filterCategory: 'Faults',
      );
      expect(faults.length, 1);
      expect(faults.first.id, 'rep-1');
      expect(faults.first.detectedDtcs, ['P0301']);
    });
  });
}
