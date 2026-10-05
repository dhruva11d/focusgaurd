/// Route paths/names as typed constants so screens never hand-type a path
/// string when navigating.
abstract final class AppRoutes {
  /// Sign in or create an account. Every launch with no signed-in account
  /// lands here first, before onboarding or any mode.
  static const String auth = '/auth';
  static const String authName = 'auth';

  static const String onboarding = '/onboarding';
  static const String onboardingName = 'onboarding';

  static const String modeSelection = '/mode-selection';
  static const String modeSelectionName = 'modeSelection';

  /// Personal Mode's home — the original FocusGuard experience.
  static const String home = '/';
  static const String homeName = 'home';

  /// Community Mode's home.
  static const String community = '/community';
  static const String communityName = 'community';

  static const String createRoom = '/community/create';
  static const String createRoomName = 'createRoom';

  static const String joinRoom = '/community/join';
  static const String joinRoomName = 'joinRoom';

  /// Reached only via in-app navigation right after creating/joining a
  /// room, with a `WaitingRoomArgs` passed as `extra` — not a deep-linkable
  /// state yet (no "current room" persisted across app restarts).
  static const String waitingRoom = '/community/room';
  static const String waitingRoomName = 'waitingRoom';

  /// Reached only from the Waiting Room once a session becomes active,
  /// with a `CommunitySessionArgs` passed as `extra`.
  static const String communitySession = '/community/session';
  static const String communitySessionName = 'communitySession';

  static const String history = '/history';
  static const String historyName = 'history';

  /// This device's own history across every room it's participated in
  /// (spec Phase 11) — separate from Personal Mode's `history` above,
  /// since the data shapes genuinely differ (a solo local session vs. a
  /// shared, server-backed room session).
  static const String communityHistory = '/community/history';
  static const String communityHistoryName = 'communityHistory';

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
