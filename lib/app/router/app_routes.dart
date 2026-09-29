/// Route paths/names as typed constants so screens never hand-type a path
/// string when navigating.
abstract final class AppRoutes {
  static const String onboarding = '/onboarding';
  static const String onboardingName = 'onboarding';

  static const String home = '/';
  static const String homeName = 'home';

  static const String history = '/history';
  static const String historyName = 'history';

  static const String settings = '/settings';
  static const String settingsName = 'settings';

  static const String sensorDiagnostics = '/settings/sensor-diagnostics';
  static const String sensorDiagnosticsName = 'sensorDiagnostics';

  static const String sessionSetup = '/session/setup';
  static const String sessionSetupName = 'sessionSetup';

  /// The single Cubit-state-driven route for placement, active monitoring,
  /// and completion — see `FocusSessionPage`.
  static const String session = '/session';
  static const String sessionName = 'session';
}
