import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:obd_vision/core/constants/app_routes.dart';
import 'package:obd_vision/core/services/app_preferences.dart';
import 'package:obd_vision/features/auth/domain/repositories/i_auth_repository.dart';
import 'package:obd_vision/features/diagnostics/presentation/bloc/dashboard_cubit.dart';
import 'package:obd_vision/features/history/presentation/bloc/history_cubit.dart';
import 'package:obd_vision/features/profile/presentation/bloc/profile_cubit.dart';
import 'package:obd_vision/features/settings/presentation/bloc/settings_cubit.dart';
import 'package:obd_vision/features/settings/presentation/bloc/settings_state.dart';
import 'package:obd_vision/features/vehicle/presentation/bloc/vehicle_cubit.dart';
import 'package:obd_vision/injection_container.dart' as di;

/// Safe optional lookup helpers for widgets that can also be rendered standalone
/// in widget tests without an ancestor [BlocProvider] or initialized [GetIt].
extension OptionalBlocContext on BuildContext {
  T? readOrNull<T>() {
    try {
      return read<T>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  T? watchOrNull<T>() {
    try {
      return watch<T>();
    } on ProviderNotFoundException {
      return null;
    }
  }
}

/// Returns a registered singleton/factory from [di.sl], or `null` when DI is uninitialized.
T? slOrNull<T extends Object>() => di.sl.isRegistered<T>() ? di.sl<T>() : null;

/// Watches [SettingsCubit] when provided above in the widget tree, falling back to [di.sl].
SettingsState watchSettingsState(BuildContext context) {
  return context.watchOrNull<SettingsCubit>()?.state ??
      slOrNull<SettingsCubit>()?.state ??
      const SettingsState();
}

/// Watches the active vehicle display name from [VehicleCubit] or [di.sl].
String watchActiveVehicleName(
  BuildContext context, {
  String fallback = 'Corolla 2018',
}) {
  return context.watchOrNull<VehicleCubit>()?.state.activeVehicle?.name ??
      slOrNull<VehicleCubit>()?.state.activeVehicle?.name ??
      fallback;
}

/// Clears auth session, local preferences, and feature cubits consistently on logout.
Future<void> performAppLogout(BuildContext context) async {
  final authRepo = slOrNull<IAuthRepository>();
  if (authRepo != null) {
    await authRepo.signOut();
  }
  final prefs = slOrNull<AppPreferences>();
  if (prefs != null) {
    await prefs.clearUserSessionData();
  }
  if (!context.mounted) return;

  context.readOrNull<ProfileCubit>()?.clearSession();
  context.readOrNull<VehicleCubit>()?.resetForLogout();
  context.readOrNull<HistoryCubit>()?.clearSession();
  context.readOrNull<DashboardCubit>()?.clearSession();

  await Navigator.of(context).pushNamedAndRemoveUntil(
    AppRoutes.signIn,
    (route) => false,
  );
}
