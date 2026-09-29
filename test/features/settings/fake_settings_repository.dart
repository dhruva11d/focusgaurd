import 'package:flutter/material.dart';
import 'package:untitled5/features/settings/domain/repositories/settings_repository.dart';

/// Test double for [SettingsRepository], backed by plain in-memory fields
/// rather than a real platform store.
class FakeSettingsRepository implements SettingsRepository {
  ThemeMode? storedThemeMode;
  Duration? storedDefaultFocusDuration;
  bool storedNotificationSilencingEnabled = false;
  bool storedHasSeenOnboarding = false;

  @override
  Future<ThemeMode?> getThemeMode() async => storedThemeMode;

  @override
  Future<void> setThemeMode(ThemeMode mode) async => storedThemeMode = mode;

  @override
  Future<Duration?> getDefaultFocusDuration() async => storedDefaultFocusDuration;

  @override
  Future<void> setDefaultFocusDuration(Duration duration) async => storedDefaultFocusDuration = duration;

  @override
  Future<bool> getNotificationSilencingEnabled() async => storedNotificationSilencingEnabled;

  @override
  Future<void> setNotificationSilencingEnabled(bool enabled) async => storedNotificationSilencingEnabled = enabled;

  @override
  Future<bool> getHasSeenOnboarding() async => storedHasSeenOnboarding;

  @override
  Future<void> setHasSeenOnboarding(bool seen) async => storedHasSeenOnboarding = seen;
}
