import 'package:get_it/get_it.dart';

import '../../features/alarm/data/repositories/asset_alarm_player.dart';
import '../../features/alarm/domain/repositories/alarm_player.dart';
import '../../features/alarm/presentation/cubit/alarm_cubit.dart';
import '../../features/background_execution/data/repositories/native_foreground_service_controller.dart';
import '../../features/auth/data/supabase_auth_repository.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/push/data/repositories/firebase_push_repository.dart';
import '../../features/push/domain/repositories/push_repository.dart';
import '../../features/background_execution/domain/repositories/foreground_service_controller.dart';
import '../../features/call_state/data/repositories/telephony_call_state_repository.dart';
import '../../features/call_state/domain/repositories/call_state_repository.dart';
import '../../features/community/data/repositories/supabase_community_session_repository.dart';
import '../../features/community/data/repositories/supabase_identity_repository.dart';
import '../../features/community/data/repositories/supabase_room_repository.dart';
import '../../features/community/data/supabase_client_provider.dart';
import '../../features/community/domain/repositories/community_session_repository.dart';
import '../../features/community/domain/repositories/identity_repository.dart';
import '../../features/community/domain/repositories/room_repository.dart';
import '../../features/community/presentation/cubit/community_focus_monitor_cubit.dart';
import '../../features/focus_session/presentation/cubit/focus_session_cubit.dart';
import '../../features/motion/data/repositories/sensors_plus_motion_sensor_repository.dart';
import '../../features/motion/domain/repositories/motion_sensor_repository.dart';
import '../../features/motion/presentation/cubit/motion_diagnostics_cubit.dart';
import '../../features/notification_policy/data/repositories/native_notification_policy_repository.dart';
import '../../features/notification_policy/domain/repositories/notification_policy_repository.dart';
import '../../features/notification_policy/presentation/cubit/notification_policy_cubit.dart';
import '../../features/physical_state/data/repositories/motion_backed_physical_state_repository.dart';
import '../../features/physical_state/domain/repositories/physical_state_repository.dart';
import '../../features/session_history/data/repositories/pending_session_store.dart';
import '../../features/session_history/data/repositories/supabase_session_history_repository.dart';
import '../../features/session_history/domain/repositories/session_history_repository.dart';
import '../../features/session_history/domain/services/session_history_recorder.dart';
import '../../features/session_history/presentation/cubit/session_history_cubit.dart';
import '../../features/settings/data/repositories/shared_preferences_settings_repository.dart';
import '../../features/settings/domain/repositories/settings_repository.dart';
import '../config/environment.dart';

/// Application-wide service locator.
///
/// Deliberately manual (no codegen) — the dependency graph is small enough
/// that generated registration would add build-time complexity without
/// buying anything. As features are added (sensors, telephony, storage),
/// each registers its repositories/services here behind their domain
/// interfaces, so the presentation layer only ever depends on abstractions.
final GetIt sl = GetIt.instance;

/// Registers every dependency the app needs at startup.
///
/// [environment] is registered with `registerSingleton`, not
/// `registerLazySingleton`: it's a plain value already known at call time
/// (chosen by which `main_*.dart` entry point ran), not something to
/// construct lazily on first use.
///
/// Five lifecycles are used deliberately:
/// - `registerFactory` for screen-scoped Cubits: a fresh instance per
///   screen, created and disposed by that screen's own `BlocProvider`
///   (e.g. `MotionDiagnosticsCubit` — a dev tool with no reason to outlive
///   its screen).
/// - `registerLazySingleton` for repositories/services that wrap a shared
///   platform resource (e.g. sensor hardware registration) — genuinely
///   shared app-wide, not owned by any one screen.
/// - `registerLazySingleton` for Cubits that must survive in-app
///   navigation (`FocusSessionCubit` — a running session cannot be tied to
///   whichever screen happens to be visible). These are provided once at
///   the app root via `create:` in `app.dart`, not per-route.
/// - `registerSingleton` for plain values already known at registration
///   time (`Environment`).
/// - `registerSingleton` (eager, not lazy) for `AlarmCubit`,
///   `SessionHistoryRecorder`, and `NotificationPolicyCubit`: nothing in
///   the UI ever requests any of them directly (they have no
///   `BlocProvider`), so a lazy registration would simply never construct
///   them. Each must already be listening to `FocusSessionCubit` before
///   the events it reacts to can happen.
void configureDependencies(Environment environment) {
  sl.registerSingleton<Environment>(environment);

  sl.registerLazySingleton<SettingsRepository>(
    SharedPreferencesSettingsRepository.new,
  );

  sl.registerLazySingleton<MotionSensorRepository>(
    SensorsPlusMotionSensorRepository.new,
  );
  sl.registerLazySingleton<PhysicalStateRepository>(
    () => MotionBackedPhysicalStateRepository(sl<MotionSensorRepository>()),
  );
  sl.registerFactory<MotionDiagnosticsCubit>(
    () => MotionDiagnosticsCubit(
      sl<MotionSensorRepository>(),
      sl<PhysicalStateRepository>(),
    ),
  );

  sl.registerLazySingleton<CallStateRepository>(
    TelephonyCallStateRepository.new,
  );
  sl.registerLazySingleton<ForegroundServiceController>(
    NativeForegroundServiceController.new,
  );
  sl.registerLazySingleton<FocusSessionCubit>(
    () => FocusSessionCubit(
      sl<PhysicalStateRepository>(),
      sl<CallStateRepository>(),
      sl<ForegroundServiceController>(),
    ),
  );

  sl.registerLazySingleton<AlarmPlayer>(AssetAlarmPlayer.new);
  sl.registerSingleton<AlarmCubit>(
    AlarmCubit(sl<AlarmPlayer>(), sl<FocusSessionCubit>()),
  );

  // Registered before anything that reads it — the eager
  // `SessionHistoryRecorder` below resolves its repository immediately.
  sl.registerLazySingleton<SupabaseClientProvider>(
    () => SupabaseClientProvider(sl<Environment>()),
  );
  sl.registerLazySingleton<PendingSessionStore>(PendingSessionStore.new);
  sl.registerLazySingleton<SessionHistoryRepository>(
    () => SupabaseSessionHistoryRepository(
      sl<SupabaseClientProvider>(),
      sl<PendingSessionStore>(),
    ),
  );
  sl.registerSingleton<SessionHistoryRecorder>(
    SessionHistoryRecorder(
      sl<FocusSessionCubit>(),
      sl<SessionHistoryRepository>(),
    ),
  );
  sl.registerFactory<SessionHistoryCubit>(
    () => SessionHistoryCubit(sl<SessionHistoryRepository>()),
  );

  sl.registerLazySingleton<NotificationPolicyRepository>(
    NativeNotificationPolicyRepository.new,
  );
  sl.registerSingleton<NotificationPolicyCubit>(
    NotificationPolicyCubit(
      sl<NotificationPolicyRepository>(),
      sl<SettingsRepository>(),
      sl<FocusSessionCubit>(),
    ),
  );

  // Community Mode — `SupabaseClientProvider` and the repositories below
  // are `registerLazySingleton`, same as everything else here, but the
  // distinction matters more for this one: nothing constructs or touches
  // Supabase until a screen actually calls `IdentityRepository`/
  // `RoomRepository`/`CommunitySessionRepository`, which is what keeps
  // Personal Mode's "never touches the network" claim true in practice
  // (see `SupabaseClientProvider`'s doc comment).
  sl.registerLazySingleton<PushRepository>(
    () => FirebasePushRepository(sl<SupabaseClientProvider>()),
  );
  sl.registerLazySingleton<AuthRepository>(
    () => SupabaseAuthRepository(
      sl<SupabaseClientProvider>(),
      sl<PushRepository>(),
      sl<PendingSessionStore>(),
    ),
  );
  sl.registerLazySingleton<IdentityRepository>(
    () => SupabaseIdentityRepository(sl<SupabaseClientProvider>()),
  );
  sl.registerLazySingleton<RoomRepository>(
    () => SupabaseRoomRepository(sl<SupabaseClientProvider>()),
  );
  sl.registerLazySingleton<CommunitySessionRepository>(
    () => SupabaseCommunitySessionRepository(sl<SupabaseClientProvider>()),
  );

  // Screen-scoped (Phase 7), like `MotionDiagnosticsCubit` — reuses the
  // exact same `PhysicalStateRepository`/`CallStateRepository`/
  // `AlarmPlayer` registrations Personal Mode already has above. See
  // `CommunityFocusMonitorCubit`'s doc comment for why it doesn't need
  // `AlarmCubit`'s eager-singleton-observer pattern.
  sl.registerFactory<CommunityFocusMonitorCubit>(
    () => CommunityFocusMonitorCubit(
      sl<PhysicalStateRepository>(),
      sl<CallStateRepository>(),
      sl<AlarmPlayer>(),
    ),
  );
}
