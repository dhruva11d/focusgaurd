import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../focus_session/domain/entities/focus_session_status.dart';
import '../../../focus_session/presentation/cubit/focus_session_cubit.dart';
import '../../../settings/domain/repositories/settings_repository.dart';
import '../../domain/repositories/notification_policy_repository.dart';

/// Engages/disengages the OS interruption filter across a focus session's
/// lifecycle (spec §23, Phase 10) — same event-driven shape as
/// `AlarmCubit`: observes [FocusSessionCubit], which has no idea this
/// class exists.
///
/// State is `true` while actively silencing, `false` otherwise — mirrors
/// `AlarmPlayState`'s reasoning: genuinely observable, worth exposing
/// (unlike `SessionHistoryRecorder`, a pure side effect with nothing
/// meaningful to watch).
///
/// Engages once a session first reaches [FocusSessionStatus.active] and
/// stays engaged through [FocusSessionStatus.interrupted]/[resuming]/
/// [paused] — deliberately *not* during [waitingForPlacement]/[arming],
/// since the user hasn't committed to focus yet and could still cancel.
/// Disengages the moment the session leaves that group (completed,
/// cancelled, or back to idle).
///
/// The setting is re-read from [SettingsRepository] on every attempt to
/// engage (not cached at construction), so a change made before a session
/// starts takes effect without needing this Cubit rebuilt. If the setting
/// is off, or [NotificationPolicyRepository.enable] fails (permission
/// revoked, platform unavailable), this Cubit simply never emits `true` —
/// spec §23 is explicit that not every platform/permission-state supports
/// this, and doing nothing is the correct, honest degradation (nothing
/// about focus detection or the alarm depends on this feature).
///
/// App-lifetime, eagerly constructed — same reasoning as `AlarmCubit`: it
/// must already be listening before a session's first `active` transition
/// can happen.
class NotificationPolicyCubit extends Cubit<bool> {
  NotificationPolicyCubit(
    this._policyRepository,
    this._settingsRepository,
    this._sessionCubit,
  ) : super(false) {
    _sub = _sessionCubit.stream
        .map((s) => s.status)
        .distinct()
        .listen(_onStatusChanged);
  }

  final NotificationPolicyRepository _policyRepository;
  final SettingsRepository _settingsRepository;
  final FocusSessionCubit _sessionCubit;
  StreamSubscription<FocusSessionStatus>? _sub;

  static const _silenceDuring = {
    FocusSessionStatus.active,
    FocusSessionStatus.interrupted,
    FocusSessionStatus.resuming,
    FocusSessionStatus.paused,
  };

  Future<void> _onStatusChanged(FocusSessionStatus status) async {
    if (_silenceDuring.contains(status)) {
      if (state) return;
      final enabled = await _settingsRepository
          .getNotificationSilencingEnabled();
      if (!enabled || isClosed) return;
      final result = await _policyRepository.enable();
      if (!isClosed && result.isSuccess) emit(true);
    } else {
      if (!state) return;
      await _policyRepository.disable();
      if (!isClosed) emit(false);
    }
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    // Safety net, same reasoning as AlarmCubit.close(): never leave the
    // device stuck silenced if this Cubit is torn down mid-session.
    if (state) unawaited(_policyRepository.disable());
    return super.close();
  }
}
