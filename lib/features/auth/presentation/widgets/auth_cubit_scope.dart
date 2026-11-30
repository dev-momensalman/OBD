import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:obd_vision/core/utils/bloc_lookup.dart';
import 'package:obd_vision/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:obd_vision/injection_container.dart' as di;

/// Reuses an ancestor [AuthCubit] when present, or supplies one from [di.sl]
/// for standalone route/widget rendering.
class AuthCubitScope extends StatelessWidget {
  final Widget child;

  const AuthCubitScope({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    if (context.readOrNull<AuthCubit>() != null) {
      return child;
    }
    if (di.sl.isRegistered<AuthCubit>()) {
      return BlocProvider<AuthCubit>(
        create: (_) => di.sl<AuthCubit>(),
        child: child,
      );
    }
    return child;
  }
}
