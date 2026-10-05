import 'package:equatable/equatable.dart';

import '../../domain/entities/session_history_stats.dart';
import '../../domain/entities/session_record.dart';

enum SessionHistoryStatus { loading, loaded, failed }

class SessionHistoryState extends Equatable {
  const SessionHistoryState({
    this.status = SessionHistoryStatus.loading,
    this.records = const [],
    this.stats = const SessionHistoryStats.empty(),
    this.todayFocusedDuration = Duration.zero,
  });

  final SessionHistoryStatus status;

  /// Oldest first, same order `SessionHistoryRepository.getAll()` returns.
  final List<SessionRecord> records;
  final SessionHistoryStats stats;
  final Duration todayFocusedDuration;

  SessionHistoryState copyWith({
    SessionHistoryStatus? status,
    List<SessionRecord>? records,
    SessionHistoryStats? stats,
    Duration? todayFocusedDuration,
  }) {
    return SessionHistoryState(
      status: status ?? this.status,
      records: records ?? this.records,
      stats: stats ?? this.stats,
      todayFocusedDuration: todayFocusedDuration ?? this.todayFocusedDuration,
    );
  }

  @override
  List<Object?> get props => [status, records, stats, todayFocusedDuration];
}
