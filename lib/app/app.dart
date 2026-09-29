import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../features/focus_session/presentation/cubit/focus_session_cubit.dart';
import 'di/injector.dart';
import 'router/app_router.dart';
import 'router/app_routes.dart';
import 'theme/app_theme.dart';
import 'theme/theme_cubit.dart';

/// Root widget: owns the router and the app-scoped Cubits.
///
/// Only Cubits that genuinely need to outlive a single screen belong at
/// this level: [ThemeCubit], and [FocusSessionCubit] — a running session
/// must not be tied to whichever screen happens to be visible (the user
/// can navigate to Settings mid-session and the countdown must keep
/// going). Screen-local Cubits are provided by each screen instead, via
/// `BlocProvider(create: (_) => sl<...>())`, so their lifecycle is tied to
/// that screen and they don't leak scope.
class FocusGuardApp extends StatelessWidget {
  const FocusGuardApp({super.key, this.initialLocation = AppRoutes.home});

  /// Where the router starts — `bootstrap.dart` passes [AppRoutes.onboarding]
  /// on a fresh install, having already checked
  /// `SettingsRepository.getHasSeenOnboarding()` before `runApp()`.
  final String initialLocation;

  @override
  Widget build(BuildContext context) {
    // Built once per app lifetime, outside the theme-driven rebuild below —
    // GoRouter must not be recreated on every theme change, or navigation
    // state (current location, back stack) would be lost each time.
    final router = buildAppRouter(initialLocation: initialLocation);

    return MultiBlocProvider(
      providers: [
        BlocProvider<ThemeCubit>(create: (_) => sl<ThemeCubit>()),
        BlocProvider<FocusSessionCubit>(create: (_) => sl<FocusSessionCubit>()),
      ],
      child: Builder(
        builder: (context) {
          final themeMode = context.watch<ThemeCubit>().state;
          return MaterialApp.router(
            title: 'FocusGuard',
            debugShowCheckedModeBanner: false,
            themeMode: themeMode,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            routerConfig: router,
          );
        },
      ),
    );
  }
}
