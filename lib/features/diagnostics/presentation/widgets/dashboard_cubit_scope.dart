import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:obd_vision/core/utils/bloc_lookup.dart';
import 'package:obd_vision/features/diagnostics/presentation/bloc/dashboard_cubit.dart';
import 'package:obd_vision/injection_container.dart' as di;

/// Reuses an ancestor [DashboardCubit] when provided by [ObdVisionApp],
/// or creates and owns a scoped [DashboardCubit] when launched standalone.
class DashboardCubitScope extends StatelessWidget {
  final Widget child;

  const DashboardCubitScope({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    if (context.readOrNull<DashboardCubit>() != null) {
      return child;
    }
    if (di.sl.isRegistered<DashboardCubit>()) {
      return BlocProvider<DashboardCubit>(
        create: (_) => di.sl<DashboardCubit>(),
        child: child,
      );
    }
    return child;
  }
}
