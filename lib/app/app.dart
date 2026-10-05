import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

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
class FocusGuardApp extends StatefulWidget {
  const FocusGuardApp({super.key, this.initialLocation = AppRoutes.home});

  /// Where the router starts — `bootstrap.dart` passes the sign-in page,
  /// onboarding, or the last-used mode, decided before `runApp()`.
  final String initialLocation;

  @override
  State<FocusGuardApp> createState() => _FocusGuardAppState();
}

class _FocusGuardAppState extends State<FocusGuardApp> {
  late final GoRouter _router = buildAppRouter(
    initialLocation: widget.initialLocation,
  );
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  StreamSubscription<RemoteMessage>? _openedSubscription;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;

  @override
  void initState() {
    super.initState();
    // Firebase isn't initialized in widget tests, and there's nothing to
    // listen for without it. A session-start tap lands on Community, where
    // the room is listed; membership is what lets the user in.
    if (Firebase.apps.isNotEmpty) {
      _openedSubscription = FirebaseMessaging.onMessageOpenedApp.listen(
        (_) => _router.go(AppRoutes.community),
      );
      _foregroundSubscription = FirebaseMessaging.onMessage.listen(
        _showSessionStartedBanner,
      );
      FirebaseMessaging.instance.getInitialMessage().then((message) {
        if (message != null) _router.go(AppRoutes.community);
      });
    }
  }

  @override
  void dispose() {
    _openedSubscription?.cancel();
    _foregroundSubscription?.cancel();
    super.dispose();
  }

  /// Android only shows a notification when the app is closed or in the
  /// background, so a session start that arrives while the app is open
  /// appears as an in-app banner instead.
  void _showSessionStartedBanner(RemoteMessage message) {
    if (message.data['type'] != 'session_started') return;
    final messenger = _messengerKey.currentState;
    if (messenger == null) return;
    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 8),
        content: Text(
          message.notification?.body ??
              'A focus session has started in one of your rooms.',
        ),
        action: SnackBarAction(
          label: 'Open',
          onPressed: () => _router.go(AppRoutes.community),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<FocusSessionCubit>(
      create: (_) => sl<FocusSessionCubit>(),
      child: MaterialApp.router(
        scaffoldMessengerKey: _messengerKey,
        title: 'FocusGuard',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        routerConfig: _router,
      ),
    );
  }
}
