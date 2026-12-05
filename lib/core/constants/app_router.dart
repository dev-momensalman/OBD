import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/auth/domain/repositories/i_auth_repository.dart';
import '../../features/auth/presentation/bloc/auth_cubit.dart';
import '../../features/auth/presentation/pages/auth_success_page.dart';
import '../../features/auth/presentation/pages/forgot_password_page.dart';
import '../../features/auth/presentation/pages/otp_verification_page.dart';
import '../../features/auth/presentation/pages/reset_password_page.dart';
import '../../features/auth/presentation/pages/sign_in_page.dart';
import '../../features/auth/presentation/pages/sign_up_page.dart';
import '../../features/diagnostics/domain/entities/diagnostic_report.dart';
import '../../features/diagnostics/presentation/pages/cockpit_hud_page.dart';
import '../../features/diagnostics/presentation/pages/live_data_page.dart';
import '../../features/diagnostics/presentation/pages/report_causes_page.dart';
import '../../features/diagnostics/presentation/pages/report_summary_page.dart';
import '../../features/history/domain/entities/activity_log_entity.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/onboarding/presentation/pages/onboarding_page.dart';
import '../../features/profile/presentation/pages/edit_profile_page.dart';
import '../../features/profile/presentation/pages/help_support_page.dart';
import '../../features/profile/presentation/pages/language_units_page.dart';
import '../../features/profile/presentation/pages/my_device_page.dart';
import '../../features/profile/presentation/pages/notifications_page.dart';
import '../../features/profile/presentation/pages/privacy_data_page.dart';
import '../../features/splash/presentation/pages/splash_page.dart';
import '../../features/vehicle/presentation/pages/add_vehicle_page.dart';
import '../../features/vehicle/presentation/pages/edit_vehicle_page.dart';
import '../../features/vehicle/presentation/pages/my_vehicle_page.dart';
import '../../features/workshops/domain/entities/service_center_entity.dart';
import '../../features/workshops/presentation/pages/book_appointment_page.dart';
import '../../features/workshops/presentation/pages/booking_confirm_page.dart';
import '../../features/workshops/presentation/pages/center_details_page.dart';
import '../../injection_container.dart' as di;
import '../services/app_preferences.dart';
import '../utils/bloc_lookup.dart';
import 'app_routes.dart';

/// Centralized Declarative Route Registry for OBD Vision.
class AppRouter {
  AppRouter._();

  static void navigateAfterSplash(BuildContext context) {
    final currentUser = slOrNull<IAuthRepository>()?.currentUser;
    final prefs = slOrNull<AppPreferences>();
    final isGuest = prefs?.isGuestSession ?? false;

    if (currentUser != null || isGuest) {
      Navigator.of(context).pushReplacementNamed(AppRoutes.home);
      return;
    }

    final hasSeenOnboarding = prefs?.hasSeenOnboarding ?? false;
    final nextRoute = hasSeenOnboarding ? AppRoutes.signIn : AppRoutes.onboarding;
    Navigator.of(context).pushReplacementNamed(nextRoute);
  }

  static Widget _withAuthCubit(Widget child) {
    return BlocProvider(
      create: (_) => di.sl<AuthCubit>(),
      child: child,
    );
  }

  static Map<String, WidgetBuilder> get routes => {
        // Onboarding
        AppRoutes.onboarding: (_) => OnboardingPage(
              preferences: slOrNull<AppPreferences>(),
            ),

        // Authentication Flow
        AppRoutes.signIn: (_) => _withAuthCubit(const SignInPage()),
        AppRoutes.signUp: (_) => _withAuthCubit(const SignUpPage()),
        AppRoutes.forgotPassword: (_) =>
            _withAuthCubit(const ForgotPasswordPage()),
        AppRoutes.resetPassword: (_) =>
            _withAuthCubit(const ResetPasswordPage()),
        AppRoutes.otpVerification: (context) {
          final email = ModalRoute.of(context)?.settings.arguments as String? ??
              'example123@gmail.com';
          final page = OtpVerificationPage(email: email);
          return di.sl.isRegistered<AuthCubit>() ? _withAuthCubit(page) : page;
        },
        AppRoutes.authSuccess: (_) => const AuthSuccessPage(),

        // Core Shell & Main Navigation Tabs
        AppRoutes.home: (_) => const HomePage(initialIndex: 0),
        AppRoutes.cockpitHud: (_) => const CockpitHudPage(),
        AppRoutes.serviceCentersList: (_) => const HomePage(initialIndex: 1),
        AppRoutes.serviceCentersMap: (_) => const HomePage(initialIndex: 1),
        AppRoutes.preCheck: (_) => const HomePage(initialIndex: 2),
        AppRoutes.scan: (_) => const HomePage(initialIndex: 2),
        AppRoutes.activity: (_) => const HomePage(initialIndex: 3),
        AppRoutes.profile: (_) => const HomePage(initialIndex: 4),

        // Diagnostics Sub-Screens
        AppRoutes.reportSummary: (context) {
          final args = ModalRoute.of(context)?.settings.arguments;
          return ReportSummaryPage(
            reportArg: args is DiagnosticReport ? args : null,
            historyLog: args is ActivityLogEntity ? args : null,
          );
        },
        AppRoutes.reportCauses: (context) {
          final args = ModalRoute.of(context)?.settings.arguments;
          return ReportCausesPage(
            reportArg: args is DiagnosticReport ? args : null,
            historyLog: args is ActivityLogEntity ? args : null,
          );
        },
        AppRoutes.liveData: (_) => const LiveDataPage(),

        // Workshops Flow
        AppRoutes.centerDetails: (context) {
          final center =
              ModalRoute.of(context)?.settings.arguments as ServiceCenterEntity?;
          return CenterDetailsPage(center: center);
        },
        AppRoutes.bookAppointment: (context) {
          final center =
              ModalRoute.of(context)?.settings.arguments as ServiceCenterEntity?;
          return BookAppointmentPage(center: center);
        },
        AppRoutes.bookingConfirm: (context) {
          final args = ModalRoute.of(context)?.settings.arguments
              as Map<String, dynamic>?;
          return BookingConfirmPage(
            center: args?['center'] as ServiceCenterEntity?,
            schedule: args?['schedule'] as String?,
            refNumber: args?['refNumber'] as String?,
            vehicleName: args?['vehicleName'] as String?,
            vehiclePlate: args?['vehiclePlate'] as String?,
            isSyncedToServer: args?['isSyncedToServer'] as bool? ?? false,
          );
        },

        // Vehicle & Profile Sub-Screens
        AppRoutes.myVehicle: (_) => const MyVehiclePage(),
        AppRoutes.addVehicle: (_) => const AddVehiclePage(),
        AppRoutes.editVehicle: (context) {
          final args = ModalRoute.of(context)?.settings.arguments
              as Map<String, dynamic>?;
          return EditVehiclePage(initialVehicle: args);
        },
        AppRoutes.myDevice: (_) => const MyDevicePage(),
        AppRoutes.notifications: (_) => const NotificationsPage(),
        AppRoutes.helpSupport: (_) => const HelpSupportPage(),
        AppRoutes.privacyData: (_) => const PrivacyDataPage(),
        AppRoutes.languageUnits: (_) => const LanguageUnitsPage(),
        AppRoutes.editProfile: (_) => const EditProfilePage(),
      };

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    if (settings.name == AppRoutes.splash) {
      return MaterialPageRoute<void>(
        builder: (context) => SplashPage(
          onAnimationComplete: () => navigateAfterSplash(context),
        ),
      );
    }
    if (settings.name == AppRoutes.home && settings.arguments is int) {
      final initialIndex = settings.arguments as int;
      return MaterialPageRoute<void>(
        builder: (_) => HomePage(initialIndex: initialIndex),
      );
    }
    return null;
  }
}
