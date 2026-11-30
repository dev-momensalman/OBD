import 'package:flutter_test/flutter_test.dart';
import 'package:obd_vision/core/errors/failures.dart';
import 'package:obd_vision/core/utils/result.dart';
import 'package:obd_vision/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:obd_vision/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:obd_vision/features/profile/domain/entities/user_profile_entity.dart';
import 'package:obd_vision/features/profile/presentation/bloc/profile_cubit.dart';
import 'package:obd_vision/features/profile/presentation/bloc/profile_state.dart';

void main() {
  group('Profile Clean Architecture Isolation', () {
    late MockProfileRemoteDataSource dataSource;
    late ProfileRepositoryImpl repository;
    late ProfileCubit cubit;

    setUp(() {
      dataSource = MockProfileRemoteDataSource();
      repository = ProfileRepositoryImpl(dataSource);
      cubit = ProfileCubit(repository);
    });

    tearDown(() {
      cubit.close();
    });

    test('Repository loads UserProfileEntity with expected vehicle and serial', () async {
      final result = await repository.getUserProfile();

      expect(result.isSuccess, isTrue);
      final Success<UserProfileEntity, Failure> successResult =
          result as Success<UserProfileEntity, Failure>;
      final profile = successResult.data;
      expect(profile.username, equals('obd_driver'));
      expect(profile.vehicleName, equals('Corolla 2018'));
      expect(profile.deviceSerial, equals('OBD-II v2.4'));
    });

    test('ProfileCubit loads and emits ProfileLoaded state successfully', () async {
      await cubit.fetchProfile();

      expect(cubit.state, isA<ProfileLoaded>());
      final loaded = cubit.state as ProfileLoaded;
      expect(loaded.profile.displayName, equals('OBD Driver'));
    });
  });
}
