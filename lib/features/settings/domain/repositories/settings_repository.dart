import 'package:flutter/material.dart';

import '../../../mode_selection/domain/entities/focus_mode.dart';

/// Local-only persistence for user settings (spec §17/§25).
///
/// `ThemeMode` is used directly as a value type here, not wrapped in a
/// domain-specific enum — `ThemeCubit` has treated it as the state type
/// since Phase 1; introducing a parallel domain enum now would just be a
/// translation layer around a value this project already treats as fine
/// to use directly.
abstract class SettingsRepository {
  Future<ThemeMode?> getThemeMode();
  Future<void> setThemeMode(ThemeMode mode);

  /// The duration to pre-select on the Session Setup screen — spec §17's
  /// "Focus: default duration" setting. Originally (Phase 9) just "remembers
  /// the last duration you chose"; Phase 11 adds an explicit Settings
  /// control that reads/writes this same value, so the two stay in sync
  /// however the user sets it.
  Future<Duration?> getDefaultFocusDuration();
  Future<void> setDefaultFocusDuration(Duration duration);

  /// Whether the user has opted into silencing device notifications (Do
  /// Not Disturb) during active focus sessions (spec §23, Phase 10).
  /// Defaults to `false` — this changes device-wide behavior, so it must
  /// be explicit opt-in, never on by default.
  Future<bool> getNotificationSilencingEnabled();
  Future<void> setNotificationSilencingEnabled(bool enabled);

  /// Whether the first-launch onboarding flow has already been shown
  /// (Phase 11). Defaults to `false` so a fresh install sees it once.
  Future<bool> getHasSeenOnboarding();
  Future<void> setHasSeenOnboarding(bool seen);

  /// Which [FocusMode] the app should boot straight into. `null` means no
  /// choice has been made yet — `bootstrap.dart` sends the user to Mode
  /// Selection in that case, never a default guess, since Personal vs.
  /// Community is a deliberate choice, not a preference to infer.
  Future<FocusMode?> getLastFocusMode();
  Future<void> setLastFocusMode(FocusMode mode);

  /// The display name shown to other participants/the host in a Community
  /// Mode room. Remembered locally after it's first entered so Create/Join
  /// Room don't ask again — this is purely a UI convenience, not the
  /// source of truth (the `profiles.display_name` row in Supabase is).
  Future<String?> getCommunityDisplayName();
  Future<void> setCommunityDisplayName(String name);
}
