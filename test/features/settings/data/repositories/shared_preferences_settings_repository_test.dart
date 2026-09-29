import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:untitled5/features/mode_selection/domain/entities/focus_mode.dart';
import 'package:untitled5/features/settings/data/repositories/shared_preferences_settings_repository.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('SharedPreferencesSettingsRepository', () {
    group('theme mode', () {
      test('getThemeMode() returns null when nothing has been persisted', () async {
        final repository = SharedPreferencesSettingsRepository();

        expect(await repository.getThemeMode(), isNull);
      });

      test('round-trips a persisted theme mode', () async {
        final repository = SharedPreferencesSettingsRepository();

        await repository.setThemeMode(ThemeMode.dark);

        expect(await repository.getThemeMode(), ThemeMode.dark);
      });

      test('persists across repository instances', () async {
        final writer = SharedPreferencesSettingsRepository();
        await writer.setThemeMode(ThemeMode.light);

        final reader = SharedPreferencesSettingsRepository();
        expect(await reader.getThemeMode(), ThemeMode.light);
      });

      test('an unrecognized stored value is ignored rather than throwing', () async {
        SharedPreferences.setMockInitialValues({'settings.themeMode': 'not-a-real-theme-mode'});
        final repository = SharedPreferencesSettingsRepository();

        expect(await repository.getThemeMode(), isNull);
      });
    });

    group('default focus duration', () {
      test('getDefaultFocusDuration() returns null when nothing has been persisted', () async {
        final repository = SharedPreferencesSettingsRepository();

        expect(await repository.getDefaultFocusDuration(), isNull);
      });

      test('round-trips a persisted duration at minute precision', () async {
        final repository = SharedPreferencesSettingsRepository();

        await repository.setDefaultFocusDuration(const Duration(minutes: 45));

        expect(await repository.getDefaultFocusDuration(), const Duration(minutes: 45));
      });

      test('a zero or negative stored value is treated as unset', () async {
        SharedPreferences.setMockInitialValues({'settings.defaultFocusDurationMinutes': 0});
        final repository = SharedPreferencesSettingsRepository();

        expect(await repository.getDefaultFocusDuration(), isNull);
      });
    });

    group('notification silencing', () {
      test('defaults to false when nothing has been persisted', () async {
        final repository = SharedPreferencesSettingsRepository();

        expect(await repository.getNotificationSilencingEnabled(), isFalse);
      });

      test('round-trips a persisted value', () async {
        final repository = SharedPreferencesSettingsRepository();

        await repository.setNotificationSilencingEnabled(true);

        expect(await repository.getNotificationSilencingEnabled(), isTrue);
      });
    });

    group('has seen onboarding', () {
      test('defaults to false when nothing has been persisted', () async {
        final repository = SharedPreferencesSettingsRepository();

        expect(await repository.getHasSeenOnboarding(), isFalse);
      });

      test('round-trips a persisted value', () async {
        final repository = SharedPreferencesSettingsRepository();

        await repository.setHasSeenOnboarding(true);

        expect(await repository.getHasSeenOnboarding(), isTrue);
      });

      test('persists across repository instances', () async {
        final writer = SharedPreferencesSettingsRepository();
        await writer.setHasSeenOnboarding(true);

        final reader = SharedPreferencesSettingsRepository();
        expect(await reader.getHasSeenOnboarding(), isTrue);
      });
    });

    group('last focus mode', () {
      test('returns null when nothing has been persisted', () async {
        final repository = SharedPreferencesSettingsRepository();

        expect(await repository.getLastFocusMode(), isNull);
      });

      test('round-trips a persisted value', () async {
        final repository = SharedPreferencesSettingsRepository();

        await repository.setLastFocusMode(FocusMode.community);

        expect(await repository.getLastFocusMode(), FocusMode.community);
      });

      test('persists across repository instances', () async {
        final writer = SharedPreferencesSettingsRepository();
        await writer.setLastFocusMode(FocusMode.personal);

        final reader = SharedPreferencesSettingsRepository();
        expect(await reader.getLastFocusMode(), FocusMode.personal);
      });

      test('an unrecognized stored value is ignored rather than throwing', () async {
        SharedPreferences.setMockInitialValues({'settings.lastFocusMode': 'not-a-real-mode'});
        final repository = SharedPreferencesSettingsRepository();

        expect(await repository.getLastFocusMode(), isNull);
      });
    });

    group('community display name', () {
      test('returns null when nothing has been persisted', () async {
        final repository = SharedPreferencesSettingsRepository();

        expect(await repository.getCommunityDisplayName(), isNull);
      });

      test('round-trips a persisted value', () async {
        final repository = SharedPreferencesSettingsRepository();

        await repository.setCommunityDisplayName('Dhruva');

        expect(await repository.getCommunityDisplayName(), 'Dhruva');
      });

      test('persists across repository instances', () async {
        final writer = SharedPreferencesSettingsRepository();
        await writer.setCommunityDisplayName('Dhruva');

        final reader = SharedPreferencesSettingsRepository();
        expect(await reader.getCommunityDisplayName(), 'Dhruva');
      });
    });
  });
}
