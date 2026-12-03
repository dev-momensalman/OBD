import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:obd_vision/core/config/app_env.dart';
import 'package:obd_vision/core/network/ai_engine_client.dart';
import 'package:obd_vision/core/services/app_preferences.dart';

// Auth
import 'package:obd_vision/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:obd_vision/features/auth/data/datasources/supabase_auth_remote_datasource.dart';
import 'package:obd_vision/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:obd_vision/features/auth/domain/repositories/i_auth_repository.dart';
import 'package:obd_vision/features/auth/domain/usecases/request_password_reset_usecase.dart';
import 'package:obd_vision/features/auth/domain/usecases/sign_in_with_email_usecase.dart';
import 'package:obd_vision/features/auth/domain/usecases/sign_up_with_email_usecase.dart';
import 'package:obd_vision/features/auth/domain/usecases/update_password_usecase.dart';
import 'package:obd_vision/features/auth/presentation/bloc/auth_cubit.dart';

// Diagnostics
import 'package:obd_vision/features/diagnostics/data/datasources/ai_diagnostic_datasource.dart';
import 'package:obd_vision/features/diagnostics/data/datasources/ble_obd_datasource.dart';
import 'package:obd_vision/features/diagnostics/data/datasources/mock_obd_datasource.dart';
import 'package:obd_vision/features/diagnostics/data/repositories/obd_repository_impl.dart';
import 'package:obd_vision/features/diagnostics/domain/repositories/i_ai_diagnostic_gateway.dart';
import 'package:obd_vision/features/diagnostics/domain/repositories/i_obd_repository.dart';
import 'package:obd_vision/features/diagnostics/domain/services/rule_engine.dart';
import 'package:obd_vision/features/diagnostics/domain/usecases/run_diagnostic_scan_usecase.dart';
import 'package:obd_vision/features/diagnostics/presentation/bloc/dashboard_cubit.dart';

// Settings
import 'package:obd_vision/features/settings/presentation/bloc/settings_cubit.dart';

// Workshops & Service Centers
import 'package:obd_vision/features/workshops/data/datasources/supabase_workshops_remote_datasource.dart';
import 'package:obd_vision/features/workshops/data/datasources/workshops_remote_datasource.dart';
import 'package:obd_vision/features/workshops/data/repositories/workshops_repository_impl.dart';
import 'package:obd_vision/features/workshops/domain/repositories/i_workshops_repository.dart';
import 'package:obd_vision/features/workshops/presentation/bloc/workshops_cubit.dart';

// Activity & History
import 'package:obd_vision/features/history/data/datasources/history_remote_datasource.dart';
import 'package:obd_vision/features/history/data/datasources/supabase_history_remote_datasource.dart';
import 'package:obd_vision/features/history/data/repositories/history_repository_impl.dart';
import 'package:obd_vision/features/history/domain/repositories/i_history_repository.dart';
import 'package:obd_vision/features/history/presentation/bloc/history_cubit.dart';

// Vehicle Management
import 'package:obd_vision/features/vehicle/presentation/bloc/vehicle_cubit.dart';

// User Profile
import 'package:obd_vision/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:obd_vision/features/profile/data/datasources/supabase_profile_remote_datasource.dart';
import 'package:obd_vision/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:obd_vision/features/profile/domain/repositories/i_profile_repository.dart';
import 'package:obd_vision/features/profile/presentation/bloc/profile_cubit.dart';

final sl = GetIt.instance;

SupabaseClient? _trySupabaseClient() {
  try {
    return Supabase.instance.client;
  } catch (_) {
    return null;
  }
}

Future<void> initDependencies({
  SharedPreferences? preferences,
  bool? useRealAuth,
  bool? useRealAi,
  bool enableTelemetryDemo = false,
}) async {
  if (sl.isRegistered<AppPreferences>()) {
    return;
  }

  // External & Local Storage
  final SharedPreferences prefs =
      preferences ?? await SharedPreferences.getInstance();
  sl.registerLazySingleton<SharedPreferences>(() => prefs);
  sl.registerLazySingleton<AppPreferences>(() => AppPreferences(sl()));

  // Shared Settings & Active Vehicle State (LazySingletons across screens)
  sl.registerLazySingleton<SettingsCubit>(
    () => SettingsCubit(preferences: sl()),
  );
  sl.registerLazySingleton<VehicleCubit>(
    () => VehicleCubit(preferences: sl()),
  );

  // Domain Services
  sl.registerLazySingleton<RuleEngine>(() => const RuleEngine());

  // Data Sources
  sl.registerLazySingleton<MockObdDataSource>(
    () => MockObdDataSource(
      enableFluctuation: enableTelemetryDemo,
      initialScenarioKey:
          sl<AppPreferences>().simulationScenarioKey ?? 'default',
    ),
  );
  sl.registerLazySingleton<BleObdDataSource>(() => BleObdDataSource());
  final supabaseClient = _trySupabaseClient();
  final enableRealAuth = (useRealAuth ?? AppEnv.useRealAuth) &&
      supabaseClient != null;
  sl.registerLazySingleton<IAuthRemoteDataSource>(
    () => enableRealAuth
        ? SupabaseAuthRemoteDataSource(supabaseClient)
        : MockAuthRemoteDataSource(),
  );

  // Tests default to offline/deterministic AI unless explicitly enabled from main()
  if (useRealAi ?? false) {
    sl.registerLazySingleton<AiEngineClient>(
      () => AiEngineClient(
        authTokenProvider: () => supabaseClient?.auth.currentSession?.accessToken,
      ),
    );
    sl.registerLazySingleton<IAiDiagnosticGateway>(
      () => AiDiagnosticRemoteDataSource(sl()),
    );
  }

  sl.registerLazySingleton<IWorkshopsRemoteDataSource>(
    () => enableRealAuth
        ? SupabaseWorkshopsRemoteDataSource(supabaseClient)
        : MockWorkshopsRemoteDataSource(),
  );
  sl.registerLazySingleton<IHistoryRemoteDataSource>(
    () => enableRealAuth
        ? SupabaseHistoryRemoteDataSource(supabaseClient)
        : MockHistoryRemoteDataSource(),
  );
  sl.registerLazySingleton<IProfileRemoteDataSource>(
    () => enableRealAuth
        ? SupabaseProfileRemoteDataSource(supabaseClient)
        : MockProfileRemoteDataSource(),
  );

  // Repositories
  sl.registerLazySingleton<IObdRepository>(
    () => ObdRepositoryImpl(
      mockDataSource: sl(),
      bleDataSource: sl(),
    ),
  );
  sl.registerLazySingleton<IAuthRepository>(
    () => AuthRepositoryImpl(
      sl(),
      preferences: sl(),
      isArabic: () => sl<SettingsCubit>().state.isArabic,
    ),
  );
  sl.registerLazySingleton<IWorkshopsRepository>(
    () => WorkshopsRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<IHistoryRepository>(
    () => HistoryRepositoryImpl(sl(), preferences: sl()),
  );
  sl.registerLazySingleton<IProfileRepository>(
    () => ProfileRepositoryImpl(sl(), preferences: sl()),
  );

  // Use Cases
  sl.registerLazySingleton<RunDiagnosticScanUseCase>(
    () => RunDiagnosticScanUseCase(
      repository: sl(),
      ruleEngine: sl(),
      aiGateway: sl.isRegistered<IAiDiagnosticGateway>()
          ? sl<IAiDiagnosticGateway>()
          : null,
      isArabic: () => sl<SettingsCubit>().state.isArabic,
      vehicleContextProvider: _buildActiveVehicleContext,
    ),
  );
  sl.registerLazySingleton<SignInWithEmailUseCase>(
    () => SignInWithEmailUseCase(sl()),
  );
  sl.registerLazySingleton<SignUpWithEmailUseCase>(
    () => SignUpWithEmailUseCase(sl()),
  );
  sl.registerLazySingleton<RequestPasswordResetUseCase>(
    () => RequestPasswordResetUseCase(sl()),
  );
  sl.registerLazySingleton<UpdatePasswordUseCase>(
    () => UpdatePasswordUseCase(sl()),
  );

  // Cubits / Blocs (Factory)
  sl.registerFactory<DashboardCubit>(
    () => DashboardCubit(
      obdRepository: sl(),
      runDiagnosticScanUseCase: sl(),
    ),
  );
  sl.registerFactory<AuthCubit>(
    () => AuthCubit(
      signInWithEmailUseCase: sl(),
      signUpWithEmailUseCase: sl(),
      requestPasswordResetUseCase: sl(),
      updatePasswordUseCase: sl(),
      authRepository: sl(),
      isArabic: () => sl<SettingsCubit>().state.isArabic,
    ),
  );
  sl.registerFactory<WorkshopsCubit>(
    () => WorkshopsCubit(sl()),
  );
  sl.registerFactory<HistoryCubit>(
    () => HistoryCubit(
      sl(),
      isArabic: () => sl<SettingsCubit>().state.isArabic,
    ),
  );
  sl.registerFactory<ProfileCubit>(
    () => ProfileCubit(
      sl(),
      authRepository: sl(),
    ),
  );
}

Map<String, dynamic>? _buildActiveVehicleContext() {
  final vehicle = sl<VehicleCubit>().state.activeVehicle;
  if (vehicle == null) {
    return null;
  }
  final make = vehicle.brand.trim();
  final rawName = vehicle.name.trim();
  final parts = rawName.isEmpty ? const <String>[] : rawName.split(RegExp(r'\s+'));
  final year = int.tryParse(vehicle.modelYear.trim());
  String? model;
  if (parts.length >= 2) {
    final firstMatchesBrand =
        make.isNotEmpty && parts.first.toLowerCase() == make.toLowerCase();
    final candidate = firstMatchesBrand ? parts[1] : parts.first;
    if (!RegExp(r'^\d{4}$').hasMatch(candidate)) {
      model = candidate;
    }
  } else if (parts.length == 1 && !RegExp(r'^\d{4}$').hasMatch(parts.first)) {
    model = parts.first;
  }

  final map = <String, dynamic>{
    if (make.isNotEmpty) 'make': make,
    if (model != null && model.isNotEmpty) 'model': model,
    if (year != null) 'year': year,
  };
  return map.isEmpty ? null : map;
}
