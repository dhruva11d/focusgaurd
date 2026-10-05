import 'package:flutter_test/flutter_test.dart';
import 'package:untitled5/app/router/app_routes.dart';
import 'package:untitled5/app/start_location.dart';
import 'package:untitled5/features/auth/domain/entities/account.dart';
import 'package:untitled5/features/mode_selection/domain/entities/focus_mode.dart';

import '../features/auth/fake_auth_repository.dart';
import '../features/settings/fake_settings_repository.dart';

/// Covers the startup routing decision: sign-in first, then onboarding, then
/// the last-used mode. Tests the pure `resolveInitialLocation` with fakes
/// rather than calling `bootstrap()`, which needs a live Supabase client.
void main() {
  const account = Account(
    id: 'user-1',
    displayName: 'Dhruva',
    role: AccountRole.general,
  );

  Future<String> locationFor({
    required FakeAuthRepository auth,
    required FakeSettingsRepository settings,
  }) {
    return resolveInitialLocation(
      authRepository: auth,
      settingsRepository: settings,
    );
  }

  test('no signed-in account goes to sign-in, even after onboarding', () async {
    final settings = FakeSettingsRepository()..storedHasSeenOnboarding = true;

    final location = await locationFor(
      auth: FakeAuthRepository(),
      settings: settings,
    );

    expect(location, AppRoutes.auth);
  });

  test('a fresh install with an account goes to onboarding', () async {
    final location = await locationFor(
      auth: FakeAuthRepository(account: account),
      settings: FakeSettingsRepository(),
    );

    expect(location, AppRoutes.onboarding);
  });

  test('onboarding seen but no mode chosen yet goes to Mode Selection', () async {
    final settings = FakeSettingsRepository()..storedHasSeenOnboarding = true;

    final location = await locationFor(
      auth: FakeAuthRepository(account: account),
      settings: settings,
    );

    expect(location, AppRoutes.modeSelection);
  });

  test('a returning Personal Mode user goes to Home', () async {
    final settings = FakeSettingsRepository()
      ..storedHasSeenOnboarding = true
      ..storedLastFocusMode = FocusMode.personal;

    final location = await locationFor(
      auth: FakeAuthRepository(account: account),
      settings: settings,
    );

    expect(location, AppRoutes.home);
  });

  test('a returning Community Mode user goes to Community home', () async {
    final settings = FakeSettingsRepository()
      ..storedHasSeenOnboarding = true
      ..storedLastFocusMode = FocusMode.community;

    final location = await locationFor(
      auth: FakeAuthRepository(account: account),
      settings: settings,
    );

    expect(location, AppRoutes.community);
  });
}
