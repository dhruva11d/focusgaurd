import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../mode_selection/domain/entities/focus_mode.dart';
import '../../domain/repositories/settings_repository.dart';

const _themeModeKey = 'settings.themeMode';
const _defaultFocusDurationMinutesKey = 'settings.defaultFocusDurationMinutes';
const _notificationSilencingEnabledKey =
    'settings.notificationSilencingEnabled';
const _hasSeenOnboardingKey = 'settings.hasSeenOnboarding';
const _lastFocusModeKey = 'settings.lastFocusMode';
const _communityDisplayNameKey = 'settings.communityDisplayName';

/// [SettingsRepository] backed by `shared_preferences`. See
/// `SharedPreferencesSessionHistoryRepository`'s doc comment for why this
/// project doesn't add an injectable-function test seam here — the
/// package's own `SharedPreferences.setMockInitialValues()` is the
/// intended one.
class SharedPreferencesSettingsRepository implements SettingsRepository {
  @override
  Future<ThemeMode?> getThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_themeModeKey);
    if (stored == null) return null;
    for (final mode in ThemeMode.values) {
      if (mode.name == stored) return mode;
    }
    return null; // unrecognized value (e.g. from a future app version) — ignore rather than throw
  }

  @override
  Future<void> setThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeModeKey, mode.name);
  }

  @override
  Future<Duration?> getDefaultFocusDuration() async {
    final prefs = await SharedPreferences.getInstance();
    final minutes = prefs.getInt(_defaultFocusDurationMinutesKey);
    if (minutes == null || minutes <= 0) return null;
    return Duration(minutes: minutes);
  }

  @override
  Future<void> setDefaultFocusDuration(Duration duration) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_defaultFocusDurationMinutesKey, duration.inMinutes);
  }

  @override
  Future<bool> getNotificationSilencingEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_notificationSilencingEnabledKey) ?? false;
  }

  @override
  Future<void> setNotificationSilencingEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_notificationSilencingEnabledKey, enabled);
  }

  @override
  Future<bool> getHasSeenOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_hasSeenOnboardingKey) ?? false;
  }

  @override
  Future<void> setHasSeenOnboarding(bool seen) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_hasSeenOnboardingKey, seen);
  }

  @override
  Future<FocusMode?> getLastFocusMode() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_lastFocusModeKey);
    if (stored == null) return null;
    for (final mode in FocusMode.values) {
      if (mode.name == stored) return mode;
    }
    return null; // unrecognized value (e.g. from a future app version) — ignore rather than throw
  }

  @override
  Future<void> setLastFocusMode(FocusMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastFocusModeKey, mode.name);
  }

  @override
  Future<String?> getCommunityDisplayName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_communityDisplayNameKey);
  }

  @override
  Future<void> setCommunityDisplayName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_communityDisplayNameKey, name);
  }
}
