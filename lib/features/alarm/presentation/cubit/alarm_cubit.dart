import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../focus_session/domain/entities/focus_session_status.dart';
import '../../../focus_session/presentation/cubit/focus_session_cubit.dart';
import '../../domain/config/alarm_config.dart';
import '../../domain/repositories/alarm_player.dart';

enum AlarmPlayState { idle, playing }

/// Connects the focus-violation event to the alarm system (spec §14).
///
/// **Event-driven, not called imperatively.** `FocusSessionCubit` has no
/// knowledge this class exists — `AlarmCubit` observes
/// [FocusSessionCubit]'s status stream and reacts, which is what keeps
/// sensor/session logic decoupled from audio playback (spec §14: "Do not
/// tightly couple sensor logic directly to audio playback"). The
/// violation *event* is the `active → interrupted` status transition
/// Phase 5 already produces; this class is purely "how that event is
/// presented to the user."
///
/// **App-lifetime singleton, eagerly created** (`registerSingleton`, not
/// `registerLazySingleton` — see `injector.dart`) — unlike
/// `FocusSessionCubit`, which only starts doing real work once
/// [FocusSessionCubit.startSession] is called, this class must already be
/// listening *before* a session exists, so it can't wait for anything in
/// the UI to lazily request it. Subscribing to a sibling Cubit's in-memory
/// stream at construction is not the kind of "persistent monitoring" spec
/// §21 warns against starting secretly at launch — that warning is about
/// hardware/sensor subscriptions (battery, privacy cost), not about one
/// Cubit listening to another.
///
/// **Stoppable, never indefinite** (spec §14): the alarm stops the moment
/// the session leaves [FocusSessionStatus.interrupted] — by the phone
/// being placed back down (resume) or the session being ended — and also
/// auto-stops after [AlarmConfig.maxDuration] regardless, so a user unable
/// to interact is never left with a phone ringing forever.
class AlarmCubit extends Cubit<AlarmPlayState> {
  AlarmCubit(this._player, this._sessionCubit) : super(AlarmPlayState.idle) {
    _onSessionStatus(_sessionCubit.state.status);
    _sessionStatusSub = _sessionCubit.stream
        .map((s) => s.status)
        .distinct()
        .listen(_onSessionStatus);
  }

  final AlarmPlayer _player;
  final FocusSessionCubit _sessionCubit;
  StreamSubscription<FocusSessionStatus>? _sessionStatusSub;
  Timer? _maxDurationTimer;

  void _onSessionStatus(FocusSessionStatus status) {
    if (status == FocusSessionStatus.interrupted) {
      _start();
    } else {
      _stop();
    }
  }

  void _start() {
    if (state == AlarmPlayState.playing) return;
    _player.start();
    emit(AlarmPlayState.playing);
    _maxDurationTimer = Timer(AlarmConfig.maxDuration, _stop);
  }

  void _stop() {
    _maxDurationTimer?.cancel();
    _maxDurationTimer = null;
    if (state == AlarmPlayState.idle) return;
    _player.stop();
    emit(AlarmPlayState.idle);
  }

  @override
  Future<void> close() {
    _sessionStatusSub?.cancel();
    _maxDurationTimer?.cancel();
    _player.stop();
    return super.close();
  }
}
