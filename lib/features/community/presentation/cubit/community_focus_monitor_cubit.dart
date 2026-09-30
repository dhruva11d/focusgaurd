import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/result.dart';
import '../../../alarm/domain/config/alarm_config.dart';
import '../../../alarm/domain/repositories/alarm_player.dart';
import '../../../call_state/domain/entities/call_state.dart';
import '../../../call_state/domain/repositories/call_state_repository.dart';
import '../../../focus_session/domain/services/call_exemption.dart';
import '../../../focus_session/domain/services/focus_violation_evaluator.dart';
import '../../../physical_state/domain/entities/physical_state.dart';
import '../../../physical_state/domain/entities/physical_state_reading.dart';
import '../../../physical_state/domain/repositories/physical_state_repository.dart';
import '../../domain/entities/community_monitor_status.dart';
import 'community_focus_monitor_state.dart';

/// Phase 7 — "connect the existing local Focus Engine": placement,
/// violation detection, and call exemption for one participant in an
/// active Community session, reusing exactly the same
/// [PhysicalStateRepository]/[CallStateRepository]/[isFocusViolation]/
/// [isCallExempt] pieces `FocusSessionCubit` already uses for Personal
/// Mode — none of that logic is duplicated or reimplemented here, only
/// the surrounding state machine.
///
/// **Deliberately has no timer/duration of its own.** `FocusSessionCubit`
/// owns a countdown because Personal Mode's session *is* that countdown;
/// a Community session's timing is the authoritative `CommunitySession`
/// from Phase 6 — every device computes the same countdown independently
/// from its `end_time`. Duplicating a second, locally-ticked timer here
/// would just be a second clock that can drift from the first. This
/// Cubit only ever answers "is this device's phone currently
/// secured/violating," nothing about how much time is left.
///
/// **Screen-scoped, not an app-lifetime singleton** (unlike
/// `FocusSessionCubit`) — a Community session only exists while
/// `CommunitySessionPage` is on screen, so monitoring starting in the
/// constructor and stopping in [close] is the direct equivalent of
/// `FocusSessionCubit`'s "monitoring starts only when a session exists"
/// rule (spec §21), just triggered by construction instead of an explicit
/// `startSession()` call — there's no earlier "singleton exists, no
/// session yet" moment for this Cubit to avoid secretly monitoring during.
///
/// **Owns its own alarm start/stop directly**, rather than a separate
/// observer Cubit watching this one (`AlarmCubit`'s pattern for Personal
/// Mode) — that indirection exists there because `AlarmCubit` must be
/// listening *before* `FocusSessionCubit` has a session at all (an eager
/// DI singleton). This Cubit has no such requirement: it's constructed
/// exactly when there's something to watch, so it can just call
/// [AlarmPlayer] itself. Same [AlarmConfig.maxDuration] safety cap.
class CommunityFocusMonitorCubit extends Cubit<CommunityFocusMonitorState> {
  CommunityFocusMonitorCubit(
    this._physicalStateRepository,
    this._callStateRepository,
    this._alarmPlayer,
  ) : super(const CommunityFocusMonitorState()) {
    _physicalStateSub = _physicalStateRepository.physicalState.listen(
      _onPhysicalStateReading,
    );
    _callStateSub = _callStateRepository.callState.listen(_onCallStateReading);
  }

  final PhysicalStateRepository _physicalStateRepository;
  final CallStateRepository _callStateRepository;
  final AlarmPlayer _alarmPlayer;

  StreamSubscription<PhysicalStateReading>? _physicalStateSub;
  StreamSubscription<Result<CallState>>? _callStateSub;
  Timer? _maxAlarmDurationTimer;

  /// See `FocusSessionCubit._lastKnownCallState`'s doc comment — identical
  /// fail-open reasoning applies here.
  CallState _lastKnownCallState = CallState.none;

  /// See `FocusSessionCubit._awaitingPostCallRearm`'s doc comment —
  /// identical post-call grace-window reasoning applies here.
  bool _awaitingPostCallRearm = false;

  void _onCallStateReading(Result<CallState> result) {
    final previous = _lastKnownCallState;
    _lastKnownCallState = result.fold(
      (callState) => callState,
      (failure) => CallState.none,
    );

    final callJustEnded =
        previous != CallState.none && _lastKnownCallState == CallState.none;
    if (callJustEnded) {
      _awaitingPostCallRearm = true;
    }
  }

  void _onPhysicalStateReading(PhysicalStateReading reading) {
    if (_awaitingPostCallRearm && reading.state == PhysicalState.faceDown) {
      _awaitingPostCallRearm = false;
    }

    if (state.status == CommunityMonitorStatus.waitingForPlacement &&
        reading.state == PhysicalState.faceDown) {
      emit(
        state.copyWith(
          status: CommunityMonitorStatus.arming,
          physicalState: reading,
        ),
      );
      emit(
        state.copyWith(
          status: CommunityMonitorStatus.secured,
          physicalState: reading,
        ),
      );
      return;
    }

    if (state.status == CommunityMonitorStatus.secured &&
        isFocusViolation(reading.state)) {
      final exempt =
          isCallExempt(_lastKnownCallState) || _awaitingPostCallRearm;
      if (exempt) {
        emit(
          state.copyWith(
            physicalState: reading,
            callExemptionCount: state.callExemptionCount + 1,
          ),
        );
      } else {
        _startViolation(reading);
      }
      return;
    }

    if (state.status == CommunityMonitorStatus.violation &&
        reading.state == PhysicalState.faceDown) {
      emit(
        state.copyWith(
          status: CommunityMonitorStatus.resuming,
          physicalState: reading,
        ),
      );
      _stopAlarm();
      emit(
        state.copyWith(
          status: CommunityMonitorStatus.secured,
          physicalState: reading,
        ),
      );
      return;
    }

    emit(state.copyWith(physicalState: reading));
  }

  void _startViolation(PhysicalStateReading reading) {
    emit(
      state.copyWith(
        status: CommunityMonitorStatus.violation,
        physicalState: reading,
        violationCount: state.violationCount + 1,
      ),
    );
    _alarmPlayer.start();
    _maxAlarmDurationTimer = Timer(AlarmConfig.maxDuration, _stopAlarm);
  }

  void _stopAlarm() {
    _maxAlarmDurationTimer?.cancel();
    _maxAlarmDurationTimer = null;
    _alarmPlayer.stop();
  }

  @override
  Future<void> close() {
    _physicalStateSub?.cancel();
    _callStateSub?.cancel();
    _maxAlarmDurationTimer?.cancel();
    _alarmPlayer.stop();
    return super.close();
  }
}
