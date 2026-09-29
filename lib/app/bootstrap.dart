import 'package:flutter/widgets.dart';

import '../features/mode_selection/domain/entities/focus_mode.dart';
import '../features/settings/domain/repositories/settings_repository.dart';
import 'app.dart';
import 'config/environment.dart';
import 'di/injector.dart';
import 'router/app_routes.dart';

/// Shared app startup, called by every `main_*.dart` entry point with that
/// flavor's [Environment].
///
/// `WidgetsFlutterBinding.ensureInitialized()` is called explicitly (rather
/// than left to `runApp`) because this function is `Future<void>` — a
/// future phase needing async setup before the widget tree exists (e.g.
/// Phase 9 opening local storage) has to await it here, before [runApp],
/// and that requires the binding to already be initialized.
///
/// Phase 11: the has-seen-onboarding check also happens here, before
/// [runApp], rather than as a go_router `redirect`. It's one
/// `SharedPreferences` read — fast enough not to delay the first frame
/// noticeably — and deciding the destination up front avoids a redirect
/// racing an async check (either blocking navigation until it resolves, or
/// flashing Home before bouncing to onboarding).
///
/// The Personal/Community mode gate follows the same pattern: once
/// onboarding is done, a `null` [FocusMode] (never chosen) sends the user
/// to Mode Selection; otherwise straight into whichever mode they last
/// used. Neither this check nor anything else in `bootstrap` ever touches
/// Supabase — only actually entering Community Mode does that.
Future<void> bootstrap(Environment environment) async {
  WidgetsFlutterBinding.ensureInitialized();
  configureDependencies(environment);

  final settingsRepository = sl<SettingsRepository>();
  final hasSeenOnboarding = await settingsRepository.getHasSeenOnboarding();
  final initialLocation = hasSeenOnboarding
      ? _homeLocationFor(await settingsRepository.getLastFocusMode())
      : AppRoutes.onboarding;

  runApp(FocusGuardApp(initialLocation: initialLocation));
}

String _homeLocationFor(FocusMode? mode) {
  return switch (mode) {
    null => AppRoutes.modeSelection,
    FocusMode.personal => AppRoutes.home,
    FocusMode.community => AppRoutes.community,
  };
}
