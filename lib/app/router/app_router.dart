import 'package:go_router/go_router.dart';

import '../shell/main_shell.dart';
import '../../features/auth/presentation/pages/auth_page.dart';
import '../../features/focus_session/presentation/pages/focus_session_page.dart';
import '../../features/focus_session/presentation/pages/session_setup_page.dart';
import '../../features/community/presentation/community_session_args.dart';
import '../../features/community/presentation/pages/community_history_page.dart';
import '../../features/community/presentation/pages/community_home_page.dart';
import '../../features/community/presentation/pages/community_session_page.dart';
import '../../features/community/presentation/pages/create_room_page.dart';
import '../../features/community/presentation/pages/join_room_page.dart';
import '../../features/community/presentation/pages/waiting_room_page.dart';
import '../../features/community/presentation/waiting_room_args.dart';
import '../../features/mode_selection/presentation/pages/mode_selection_page.dart';
import '../../features/motion/presentation/pages/sensor_diagnostics_page.dart';
import '../../features/onboarding/presentation/pages/onboarding_page.dart';
import '../../features/session_history/presentation/pages/session_history_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import 'app_routes.dart';

/// The app's single [GoRouter] instance.
///
/// go_router (declarative, typed routes) is chosen over raw `Navigator`
/// because later phases need to deep-link into the app from outside normal
/// navigation — a notification tap opening the violation screen (Phase 6),
/// or an alarm launching the app directly to an active session (Phase 8).
/// A flat route list is enough for now; nested/shell routes can be
/// introduced later without changing this file's shape.
///
/// [initialLocation] lets `bootstrap.dart` route straight to onboarding on
/// a fresh install (Phase 11) without a redirect callback — the
/// has-seen-onboarding check is async (SharedPreferences), and go_router's
/// `redirect` running before that check resolves would either block the
/// first frame or flash Home before bouncing to onboarding. Deciding the
/// destination once, before the router is even built, avoids both.
GoRouter buildAppRouter({String initialLocation = AppRoutes.home}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: AppRoutes.auth,
        name: AppRoutes.authName,
        builder: (context, state) => AuthPage(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        name: AppRoutes.onboardingName,
        builder: (context, state) => OnboardingPage(),
      ),
      GoRoute(
        path: AppRoutes.modeSelection,
        name: AppRoutes.modeSelectionName,
        builder: (context, state) => ModeSelectionPage(),
      ),
      GoRoute(
        path: AppRoutes.home,
        name: AppRoutes.homeName,
        builder: (context, state) => const MainShell(),
      ),
      GoRoute(
        path: AppRoutes.community,
        name: AppRoutes.communityName,
        builder: (context, state) => CommunityHomePage(),
      ),
      GoRoute(
        path: AppRoutes.createRoom,
        name: AppRoutes.createRoomName,
        builder: (context, state) => CreateRoomPage(),
      ),
      GoRoute(
        path: AppRoutes.joinRoom,
        name: AppRoutes.joinRoomName,
        builder: (context, state) => JoinRoomPage(),
      ),
      GoRoute(
        path: AppRoutes.waitingRoom,
        name: AppRoutes.waitingRoomName,
        builder: (context, state) =>
            WaitingRoomPage(args: state.extra as WaitingRoomArgs),
      ),
      GoRoute(
        path: AppRoutes.communitySession,
        name: AppRoutes.communitySessionName,
        builder: (context, state) =>
            CommunitySessionPage(args: state.extra as CommunitySessionArgs),
      ),
      GoRoute(
        path: AppRoutes.communityHistory,
        name: AppRoutes.communityHistoryName,
        builder: (context, state) => CommunityHistoryPage(),
      ),
      GoRoute(
        path: AppRoutes.history,
        name: AppRoutes.historyName,
        builder: (context, state) => const SessionHistoryPage(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        name: AppRoutes.settingsName,
        builder: (context, state) => SettingsPage(),
      ),
      GoRoute(
        path: AppRoutes.sensorDiagnostics,
        name: AppRoutes.sensorDiagnosticsName,
        builder: (context, state) => const SensorDiagnosticsPage(),
      ),
      GoRoute(
        path: AppRoutes.sessionSetup,
        name: AppRoutes.sessionSetupName,
        builder: (context, state) => SessionSetupPage(),
      ),
      GoRoute(
        path: AppRoutes.session,
        name: AppRoutes.sessionName,
        builder: (context, state) => const FocusSessionPage(),
      ),
    ],
  );
}
