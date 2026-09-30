import 'dart:async';

import '../../../focus_session/domain/entities/focus_session_status.dart';
import '../../../focus_session/presentation/cubit/focus_session_cubit.dart';
import '../entities/session_outcome.dart';
import '../entities/session_record.dart';
import '../repositories/session_history_repository.dart';

/// Observes [FocusSessionCubit] and persists a [SessionRecord] the moment
/// a session reaches a terminal status — completed or cancelled.
///
/// Event-driven, same shape as `AlarmCubit` (Phase 6): `FocusSessionCubit`
/// has no knowledge this class exists, keeping session execution decoupled
/// from persistence. Not a Cubit itself, deliberately — unlike `AlarmCubit`
/// (whose playing/idle state is genuinely observable and tested), this
/// class has no state of its own worth exposing; it is a pure side effect.
///
/// App-lifetime, eagerly constructed (like `AlarmCubit`/eager DI
/// registration) — it must already be listening before any session ends,
/// which can happen at any point after the singleton graph is wired up.
class SessionHistoryRecorder {
  SessionHistoryRecorder(this._sessionCubit, this._historyRepository) {
    _sub = _sessionCubit.stream
        .map((s) => s.status)
        .distinct()
        .listen(_onStatusChanged);
  }

  final FocusSessionCubit _sessionCubit;
  final SessionHistoryRepository _historyRepository;
  StreamSubscription<FocusSessionStatus>? _sub;

  void _onStatusChanged(FocusSessionStatus status) {
    final outcome = switch (status) {
      FocusSessionStatus.completed => SessionOutcome.completed,
      FocusSessionStatus.cancelled => SessionOutcome.cancelled,
      _ => null,
    };
    if (outcome == null) return;

    final state = _sessionCubit.state;
    final startedAt = state.startedAt;
    // Defensive: a session that reached a terminal status always passed
    // through startSession() first, which always sets startedAt — this
    // should be unreachable, but a malformed record is worse than a
    // silently skipped one (spec §31: never fabricate data).
    if (startedAt == null) return;

    unawaited(
      _historyRepository.record(
        SessionRecord(
          startedAt: startedAt,
          totalDuration: state.totalDuration,
          focusedDuration: state.totalDuration - state.remaining,
          outcome: outcome,
          violationCount: state.violationCount,
          callExemptionCount: state.callExemptionCount,
        ),
      ),
    );
  }

  Future<void> dispose() async {
    await _sub?.cancel();
  }
}
