import 'package:flutter_test/flutter_test.dart';
import 'package:untitled5/features/session_history/domain/entities/session_history_stats.dart';
import 'package:untitled5/features/session_history/domain/entities/session_outcome.dart';
import 'package:untitled5/features/session_history/domain/entities/session_record.dart';

SessionRecord _record({
  required Duration focusedDuration,
  SessionOutcome outcome = SessionOutcome.completed,
  int violationCount = 0,
  int callExemptionCount = 0,
}) {
  return SessionRecord(
    startedAt: DateTime(2026, 1, 1),
    totalDuration: focusedDuration,
    focusedDuration: focusedDuration,
    outcome: outcome,
    violationCount: violationCount,
    callExemptionCount: callExemptionCount,
  );
}

void main() {
  group('SessionHistoryStats.compute', () {
    test('an empty record list produces empty stats, not an error', () {
      final stats = SessionHistoryStats.compute(const []);

      expect(stats, const SessionHistoryStats.empty());
    });

    test('counts completed vs. cancelled correctly', () {
      final stats = SessionHistoryStats.compute([
        _record(focusedDuration: const Duration(minutes: 10)),
        _record(focusedDuration: const Duration(minutes: 5), outcome: SessionOutcome.cancelled),
        _record(focusedDuration: const Duration(minutes: 20)),
      ]);

      expect(stats.totalSessions, 3);
      expect(stats.completedSessions, 2);
    });

    test('a session counts as interrupted whenever violationCount > 0, regardless of outcome', () {
      final stats = SessionHistoryStats.compute([
        _record(focusedDuration: const Duration(minutes: 10), violationCount: 2),
        _record(focusedDuration: const Duration(minutes: 5), outcome: SessionOutcome.cancelled, violationCount: 1),
        _record(focusedDuration: const Duration(minutes: 20)),
      ]);

      expect(stats.interruptedSessions, 2);
    });

    test('sums focused duration, violations, and call exemptions across all records', () {
      final stats = SessionHistoryStats.compute([
        _record(focusedDuration: const Duration(minutes: 10), violationCount: 1, callExemptionCount: 2),
        _record(focusedDuration: const Duration(minutes: 20), violationCount: 3, callExemptionCount: 0),
      ]);

      expect(stats.totalFocusedDuration, const Duration(minutes: 30));
      expect(stats.totalViolations, 4);
      expect(stats.totalCallExemptions, 2);
    });

    test('average session length divides total focused duration by session count', () {
      final stats = SessionHistoryStats.compute([
        _record(focusedDuration: const Duration(minutes: 10)),
        _record(focusedDuration: const Duration(minutes: 30)),
      ]);

      expect(stats.averageSessionLength, const Duration(minutes: 20));
    });

    test('longest uninterrupted session ignores sessions that had a violation', () {
      final stats = SessionHistoryStats.compute([
        _record(focusedDuration: const Duration(minutes: 45), violationCount: 1), // longest overall, but interrupted
        _record(focusedDuration: const Duration(minutes: 25)),
        _record(focusedDuration: const Duration(minutes: 10)),
      ]);

      expect(stats.longestUninterruptedSession, const Duration(minutes: 25));
    });

    test('longest uninterrupted session is zero when every session had a violation', () {
      final stats = SessionHistoryStats.compute([
        _record(focusedDuration: const Duration(minutes: 45), violationCount: 1),
      ]);

      expect(stats.longestUninterruptedSession, Duration.zero);
    });
  });

  group('SessionRecord.wasInterrupted', () {
    test('is true when violationCount is positive', () {
      expect(_record(focusedDuration: Duration.zero, violationCount: 1).wasInterrupted, isTrue);
    });

    test('is false when violationCount is zero', () {
      expect(_record(focusedDuration: Duration.zero).wasInterrupted, isFalse);
    });
  });
}
