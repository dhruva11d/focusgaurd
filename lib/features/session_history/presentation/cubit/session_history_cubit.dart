import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/session_history_stats.dart';
import '../../domain/entities/session_record.dart';
import '../../domain/repositories/session_history_repository.dart';
import '../../domain/services/today_focused_duration.dart';
import 'session_history_state.dart';

/// Loads persisted session history and derives display-ready stats from
/// it (spec §16 Home screen, §26 session statistics).
///
/// Screen-scoped (factory-registered), like `MotionDiagnosticsCubit` — it
/// just loads data and has nothing that needs to keep running once its
/// screen is gone, unlike `FocusSessionCubit`/`AlarmCubit`.
///
/// [now] is injected (defaulting to [DateTime.now]) purely so "today's
/// focused duration" is deterministically testable — same technique used
/// throughout this project's other repositories/services for anything
/// that would otherwise depend on an untestable ambient source.
class SessionHistoryCubit extends Cubit<SessionHistoryState> {
  SessionHistoryCubit(this._repository, {DateTime Function()? now})
    : _now = now ?? DateTime.now,
      super(const SessionHistoryState()) {
    load();
  }

  final SessionHistoryRepository _repository;
  final DateTime Function() _now;

  Future<void> load() async {
    // Never leave the UI stuck showing a loading spinner forever (spec
    // §31) — a repository failure degrades to "no history yet" rather
    // than an unrecoverable state.
    List<SessionRecord> records;
    try {
      records = await _repository.getAll();
    } catch (_) {
      records = const [];
    }

    if (isClosed) return;
    emit(
      SessionHistoryState(
        status: SessionHistoryStatus.loaded,
        records: records,
        stats: SessionHistoryStats.compute(records),
        todayFocusedDuration: totalFocusedDurationOn(records, _now()),
      ),
    );
  }
}
