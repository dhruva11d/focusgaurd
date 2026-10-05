import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/auth/domain/repositories/auth_repository.dart';
import '../features/push/domain/repositories/push_repository.dart';
import '../firebase_options.dart';
import 'router/app_routes.dart';
import '../features/settings/domain/repositories/settings_repository.dart';
import 'app.dart';
import 'config/environment.dart';
import 'di/injector.dart';
import 'session_sync_trigger.dart';
import 'start_location.dart';

const _deviceHistoryDiscardedKey = 'accounts.device_history_discarded_v1';

/// The on-device history store that accounts replaced. Only read here, to
/// delete it once.
const _deviceHistoryStorageKey = 'session_history.records';

/// Shared app startup, called by every `main_*.dart` entry point with that
/// flavor's [Environment].
///
/// `WidgetsFlutterBinding.ensureInitialized()` is called explicitly (rather
/// than left to `runApp`) because this function is `Future<void>` — startup
/// awaits async checks (settings, the signed-in account) before [runApp],
/// and that requires the binding to already be initialized.
///
/// Every launch starts at sign-in unless a verified account is already
/// signed in. Deciding the destination up front, before the router is
/// built, avoids a redirect racing an async check.
Future<void> bootstrap(Environment environment) async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  configureDependencies(environment);

  await _discardDeviceHistoryOnce();

  final initialLocation = await resolveInitialLocation(
    authRepository: sl<AuthRepository>(),
    settingsRepository: sl<SettingsRepository>(),
  );
  if (initialLocation != AppRoutes.auth) {
    unawaited(sl<PushRepository>().registerDevice());
  }
  SessionSyncTrigger().start();

  runApp(FocusGuardApp(initialLocation: initialLocation));
}

/// Accounts replace device-only history: the first launch of the account
/// build deletes whatever was stored locally, once. Not migrated — the
/// user chose to start clean.
Future<void> _discardDeviceHistoryOnce() async {
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getBool(_deviceHistoryDiscardedKey) ?? false) {
    return;
  }
  await prefs.remove(_deviceHistoryStorageKey);
  await prefs.setBool(_deviceHistoryDiscardedKey, true);
}
