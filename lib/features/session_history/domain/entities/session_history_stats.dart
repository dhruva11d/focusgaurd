import 'package:equatable/equatable.dart';

import 'session_outcome.dart';
import 'session_record.dart';

/// All-time statistics derived from the full session history (spec §26:
/// "total focus time, completed sessions, interrupted sessions, average
/// session length, violations per session, call exemptions, longest
/// uninterrupted focus period").
///
/// Pure and deterministic — computed from whatever list of records it's
/// given, no dependency on the repository or a clock. "Interrupted" here
/// means "had at least one violation", independent of whether the session
/// was ultimately completed or cancelled early — a session can recover
/// from a violation (Phase 5) and still finish.
class SessionHistoryStats extends Equatable {
  const SessionHistoryStats({
    required this.totalSessions,
    required this.completedSessions,
    required this.interruptedSessions,
    required this.totalFocusedDuration,
    required this.averageSessionLength,
    required this.totalViolations,
    required this.totalCallExemptions,
    required this.longestUninterruptedSession,
  });

  const SessionHistoryStats.empty()
    : totalSessions = 0,
      completedSessions = 0,
      interruptedSessions = 0,
      totalFocusedDuration = Duration.zero,
      averageSessionLength = Duration.zero,
      totalViolations = 0,
      totalCallExemptions = 0,
      longestUninterruptedSession = Duration.zero;

  factory SessionHistoryStats.compute(List<SessionRecord> records) {
    if (records.isEmpty) return const SessionHistoryStats.empty();

    var totalFocused = Duration.zero;
    var interrupted = 0;
    var completed = 0;
    var totalViolations = 0;
    var totalExemptions = 0;
    var longestUninterrupted = Duration.zero;

    for (final record in records) {
      totalFocused += record.focusedDuration;
      totalViolations += record.violationCount;
      totalExemptions += record.callExemptionCount;
      if (record.outcome == SessionOutcome.completed) completed++;
      if (record.wasInterrupted) {
        interrupted++;
      } else if (record.focusedDuration > longestUninterrupted) {
        longestUninterrupted = record.focusedDuration;
      }
    }

    return SessionHistoryStats(
      totalSessions: records.length,
      completedSessions: completed,
      interruptedSessions: interrupted,
      totalFocusedDuration: totalFocused,
      averageSessionLength: Duration(
        microseconds: totalFocused.inMicroseconds ~/ records.length,
      ),
      totalViolations: totalViolations,
      totalCallExemptions: totalExemptions,
      longestUninterruptedSession: longestUninterrupted,
    );
  }

  final int totalSessions;
  final int completedSessions;
  final int interruptedSessions;
  final Duration totalFocusedDuration;
  final Duration averageSessionLength;
  final int totalViolations;
  final int totalCallExemptions;
  final Duration longestUninterruptedSession;

  @override
  List<Object?> get props => [
    totalSessions,
    completedSessions,
    interruptedSessions,
    totalFocusedDuration,
    averageSessionLength,
    totalViolations,
    totalCallExemptions,
    longestUninterruptedSession,
  ];
}
