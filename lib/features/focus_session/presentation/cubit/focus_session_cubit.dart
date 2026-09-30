import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/result.dart';
import '../../../background_execution/domain/repositories/foreground_service_controller.dart';
import '../../../call_state/domain/entities/call_state.dart';
import '../../../call_state/domain/repositories/call_state_repository.dart';
import '../../../physical_state/domain/entities/physical_state.dart';
import '../../../physical_state/domain/entities/physical_state_reading.dart';
import '../../../physical_state/domain/repositories/physical_state_repository.dart';
import '../../domain/entities/focus_session_status.dart';
import '../../domain/entities/focus_timer.dart';
import '../../domain/services/call_exemption.dart';
import '../../domain/services/focus_violation_evaluator.dart';
import 'focus_session_state.dart';

/// Owns the focus session end to end: placement watching, arming, the
/// countdown, violation detection/recovery (with call exemption), and
/// ending (early or on completion).
///
/// **App-lifetime singleton, not screen-scoped.** Unlike
/// `MotionDiagnosticsCubit` (a dev tool, correctly disposed when its screen
/// closes), a running session must survive the user navigating elsewhere
/// in the app — that's the whole point of spec §7's session/UI separation.
/// This Cubit is registered as a DI singleton and provided once at the app
/// root (see `app.dart`), not created per-route.
///
/// **Monitoring starts only when [startSession] is called** — the
/// singleton existing at app launch does not itself subscribe to anything
/// (spec §21: "do not secretly start persistent monitoring when the
/// application launches"). Both the physical-state and call-state
/// subscriptions, once started, stay open for the whole session.
///
/// **Violation handling (Phase 5)** reuses the exact same "confirmed
/// face-down" signal that arms the session in the first place: recovering
/// from [FocusSessionStatus.interrupted] requires the identical evidence
/// (a [PhysicalState.faceDown] reading) as the original arm.
///
/// **Call exemption (Phase 7, spec §2/§13)** wraps around the violation
/// decision without changing it — see [isCallExempt]. Two things worth
/// being explicit about:
/// - **Fails open, not closed.** If [CallStateRepository] reports a
///   failure (permission denied, or the platform doesn't support it —
///   this is fundamentally impossible on iOS, not just unimplemented),
///   [_lastKnownCallState] is treated as [CallState.none] — i.e. normal
///   violation detection keeps working. The alternative (fail closed:
///   treat "can't tell if there's a call" as "assume exempt") would mean
///   a permission the user might have denied silently disables the
///   app's entire core feature — far worse than an occasional false
///   alarm during a call, which the user can plainly see is wrong and
///   dismiss.
/// - **Post-call grace, not an instant resume.** Spec §13: ending a call
///   must not instantly re-arm detection — the phone must be confirmed
///   face-down again first (spec: "CALL ENDED → WAIT → PHONE RETURNS
///   FACE-DOWN → STABLE → RE-ARM"), exactly mirroring the interruption
///   recovery flow. See [_awaitingPostCallRearm].
///
/// **Background survival (Phase 8, spec §21/§29)**: [startSession] also
/// starts a native foreground service ([ForegroundServiceController]) that
/// keeps this process alive with the screen off or the app backgrounded,
/// stopped again in [_finish]/[close]. This Cubit doesn't otherwise change
/// for backgrounding — its streams/timers keep running regardless of
/// widget visibility; the service's only job is stopping Android from
/// killing the process that they're running in. See
/// `ForegroundServiceController`'s doc comment for this design's honest
/// limitations.
class FocusSessionCubit extends Cubit<FocusSessionState> {
  FocusSessionCubit(
    this._physicalStateRepository,
    this._callStateRepository,
    this._foregroundServiceController, {
    Duration tickInterval = const Duration(seconds: 1),
  }) : _tickInterval = tickInterval,
       super(const FocusSessionState());

  final PhysicalStateRepository _physicalStateRepository;
  final CallStateRepository _callStateRepository;
  final ForegroundServiceController _foregroundServiceController;
  final Duration _tickInterval;

  StreamSubscription<PhysicalStateReading>? _physicalStateSub;
  StreamSubscription<Result<CallState>>? _callStateSub;
  Timer? _ticker;
  FocusTimer? _timer;

  /// Last call state actually observed, or [CallState.none] if nothing has
  /// been observed yet or the repository is failing (fail-open — see class
  /// doc). Not part of [FocusSessionState]: nothing in the UI needs to
  /// show it (spec §16 doesn't ask for call status on any session screen).
  CallState _lastKnownCallState = CallState.none;

  /// True from the moment a call ends until a confirmed face-down reading
  /// arrives — suppresses violation detection during that grace window
  /// even though [_lastKnownCallState] is already back to [CallState.none].
  bool _awaitingPostCallRearm = false;

  static const _activeLifecycle = {
    FocusSessionStatus.waitingForPlacement,
    FocusSessionStatus.arming,
    FocusSessionStatus.active,
    FocusSessionStatus.paused,
    FocusSessionStatus.interrupted,
    FocusSessionStatus.resuming,
  };

  /// Begins a new session. Ignored if one is already running — callers
  /// (the Session Setup screen) are expected not to offer this action
  /// while a session is in progress, but the guard makes the Cubit safe
  /// against being called that way anyway rather than silently clobbering
  /// an in-progress session.
  void startSession(Duration duration) {
    if (_activeLifecycle.contains(state.status)) return;

    _timer = FocusTimer.initial(duration);
    _lastKnownCallState = CallState.none;
    _awaitingPostCallRearm = false;
    emit(
      FocusSessionState(
        status: FocusSessionStatus.waitingForPlacement,
        startedAt: DateTime.now(),
        totalDuration: duration,
        remaining: duration,
      ),
    );
    _physicalStateSub = _physicalStateRepository.physicalState.listen(
      _onPhysicalStateReading,
    );
    _callStateSub = _callStateRepository.callState.listen(_onCallStateReading);
    unawaited(_foregroundServiceController.start());
  }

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

    if (state.status == FocusSessionStatus.waitingForPlacement &&
        reading.state == PhysicalState.faceDown) {
      emit(
        state.copyWith(
          status: FocusSessionStatus.arming,
          physicalState: reading,
        ),
      );
      _arm();
      return;
    }

    if (state.status == FocusSessionStatus.active &&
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
        _interrupt(reading);
      }
      return;
    }

    if (state.status == FocusSessionStatus.interrupted &&
        reading.state == PhysicalState.faceDown) {
      emit(
        state.copyWith(
          status: FocusSessionStatus.resuming,
          physicalState: reading,
        ),
      );
      _resumeAfterInterruption();
      return;
    }

    emit(state.copyWith(physicalState: reading));
  }

  void _arm() {
    _timer = _timer!.start();
    _enterActive();
  }

  void _resumeAfterInterruption() {
    _timer = _timer!.resume();
    _enterActive();
  }

  void _enterActive() {
    emit(
      state.copyWith(
        status: FocusSessionStatus.active,
        remaining: _timer!.remaining,
      ),
    );
    _ticker = Timer.periodic(_tickInterval, (_) => _onTick());
  }

  void _onTick() {
    final timer = _timer;
    if (timer == null) return;
    final next = timer.tick(_tickInterval);
    _timer = next;
    if (next.status == FocusTimerStatus.completed) {
      _finish(FocusSessionStatus.completed, next.remaining);
    } else {
      emit(state.copyWith(remaining: next.remaining));
    }
  }

  /// A violation was detected while actively monitoring: pause the
  /// countdown (spec §15: "FOCUS VIOLATION → PAUSE TIMER") and count it.
  /// Counted once per episode — while already [FocusSessionStatus.interrupted],
  /// this method's caller-side guard (`status == active`) prevents further
  /// qualifying readings from incrementing the count again.
  void _interrupt(PhysicalStateReading reading) {
    _pauseTicker();
    emit(
      state.copyWith(
        status: FocusSessionStatus.interrupted,
        physicalState: reading,
        violationCount: state.violationCount + 1,
      ),
    );
  }

  /// Pauses the countdown without ending the session. No Phase 4/5 UI
  /// calls this directly (see [FocusSessionStatus.paused]'s doc comment) —
  /// it exists because spec §15 requires the capability. Distinct from
  /// [_interrupt]: this is for a hypothetical future user-initiated pause,
  /// not violation handling.
  void pause() {
    if (state.status != FocusSessionStatus.active) return;
    _pauseTicker();
    emit(state.copyWith(status: FocusSessionStatus.paused));
  }

  void resume() {
    if (state.status != FocusSessionStatus.paused) return;
    _timer = _timer!.resume();
    _enterActive();
  }

  void _pauseTicker() {
    _timer = _timer!.pause();
    _ticker?.cancel();
    _ticker = null;
  }

  /// Ends the session before its duration elapses. Always available while
  /// a session is running, including while interrupted (spec §3: the user
  /// must always be able to stop a focus session; spec §16's Violation
  /// screen must offer this too).
  void endSession() {
    if (!_activeLifecycle.contains(state.status)) return;
    _finish(FocusSessionStatus.cancelled, state.remaining);
  }

  void _finish(FocusSessionStatus status, Duration remaining) {
    _ticker?.cancel();
    _ticker = null;
    _physicalStateSub?.cancel();
    _physicalStateSub = null;
    _callStateSub?.cancel();
    _callStateSub = null;
    unawaited(_foregroundServiceController.stop());
    emit(state.copyWith(status: status, remaining: remaining));
  }

  @override
  Future<void> close() {
    _ticker?.cancel();
    _physicalStateSub?.cancel();
    _callStateSub?.cancel();
    unawaited(_foregroundServiceController.stop());
    return super.close();
  }
}
