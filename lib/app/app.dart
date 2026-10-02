import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../features/focus_session/presentation/cubit/focus_session_cubit.dart';
import 'di/injector.dart';
import 'router/app_router.dart';
import 'router/app_routes.dart';
import 'theme/app_theme.dart';

/// Root widget: owns the router and the app-scoped Cubits.
///
/// Light mode only — no [ThemeMode]/Appearance setting. `theme:` alone
/// (no `darkTheme`, no `themeMode`) means `MaterialApp.router` always
/// resolves to [AppTheme.light], regardless of the device's own system
/// theme.
///
/// [FocusSessionCubit] is the one Cubit that needs to outlive a single
/// screen — a running session must not be tied to whichever screen
/// happens to be visible (the user can navigate to Settings mid-session
/// and the countdown must keep going). Screen-local Cubits are provided
/// by each screen instead, via `BlocProvider(create: (_) => sl<...>())`,
/// so their lifecycle is tied to that screen and they don't leak scope.
class FocusGuardApp extends StatelessWidget {
  const FocusGuardApp({super.key, this.initialLocation = AppRoutes.home});

  /// Where the router starts — `bootstrap.dart` passes [AppRoutes.onboarding]
  /// on a fresh install, having already checked
  /// `SettingsRepository.getHasSeenOnboarding()` before `runApp()`.
  final String initialLocation;

  @override
  Widget build(BuildContext context) {
    final router = buildAppRouter(initialLocation: initialLocation);

    return BlocProvider<FocusSessionCubit>(
      create: (_) => sl<FocusSessionCubit>(),
      child: MaterialApp.router(
        title: 'FocusGuard',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        routerConfig: router,
      ),
    );
  }
}
