import '../features/auth/domain/repositories/auth_repository.dart';
import '../features/mode_selection/domain/entities/focus_mode.dart';
import '../features/settings/domain/repositories/settings_repository.dart';
import 'router/app_routes.dart';

/// Where the app starts: the sign-in page unless a verified account is
/// already signed in, otherwise [startLocationAfterSignIn].
Future<String> resolveInitialLocation({
  required AuthRepository authRepository,
  required SettingsRepository settingsRepository,
}) async {
  final account = (await authRepository.currentAccount()).fold(
    (account) => account,
    (_) => null,
  );
  if (account == null) {
    return AppRoutes.auth;
  }
  return startLocationAfterSignIn(settingsRepository);
}

/// Where a signed-in user goes next: onboarding on first run, otherwise
/// the mode they last used. Shared by app startup and the sign-in page so
/// both routes land a user in the same place.
Future<String> startLocationAfterSignIn(SettingsRepository settings) async {
  if (!await settings.getHasSeenOnboarding()) {
    return AppRoutes.onboarding;
  }
  return switch (await settings.getLastFocusMode()) {
    null => AppRoutes.modeSelection,
    FocusMode.personal => AppRoutes.home,
    FocusMode.community => AppRoutes.community,
  };
}
