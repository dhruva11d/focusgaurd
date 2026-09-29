import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:untitled5/app/theme/theme_cubit.dart';

import '../../features/settings/fake_settings_repository.dart';

void main() {
  group('ThemeCubit', () {
    test('initial state is ThemeMode.system before persisted load resolves', () {
      expect(ThemeCubit(FakeSettingsRepository()).state, ThemeMode.system);
    });

    test('loads a persisted theme mode asynchronously after construction', () async {
      final repository = FakeSettingsRepository()..storedThemeMode = ThemeMode.dark;
      final cubit = ThemeCubit(repository);
      addTearDown(cubit.close);

      await Future<void>.delayed(Duration.zero);

      expect(cubit.state, ThemeMode.dark);
    });

    blocTest<ThemeCubit, ThemeMode>(
      'setThemeMode(dark) emits ThemeMode.dark',
      build: () => ThemeCubit(FakeSettingsRepository()),
      act: (cubit) => cubit.setThemeMode(ThemeMode.dark),
      expect: () => [ThemeMode.dark],
    );

    blocTest<ThemeCubit, ThemeMode>(
      'setThemeMode(light) then setThemeMode(system) emits both in order',
      build: () => ThemeCubit(FakeSettingsRepository()),
      act: (cubit) => cubit
        ..setThemeMode(ThemeMode.light)
        ..setThemeMode(ThemeMode.system),
      expect: () => [ThemeMode.light, ThemeMode.system],
    );

    test('setThemeMode persists the chosen mode', () async {
      final repository = FakeSettingsRepository();
      final cubit = ThemeCubit(repository);
      addTearDown(cubit.close);

      cubit.setThemeMode(ThemeMode.dark);
      await Future<void>.delayed(Duration.zero);

      expect(repository.storedThemeMode, ThemeMode.dark);
    });
  });
}
