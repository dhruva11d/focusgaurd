import 'package:flutter_test/flutter_test.dart';
import 'package:untitled5/features/session_history/domain/entities/session_outcome.dart';
import 'package:untitled5/features/session_history/domain/entities/session_record.dart';
import 'package:untitled5/features/session_history/domain/services/weekly_focus_summary.dart';

SessionRecord _record(DateTime at, int minutes, {int violations = 0}) {
  return SessionRecord(
    startedAt: at,
    totalDuration: Duration(minutes: minutes),
    focusedDuration: Duration(minutes: minutes),
    outcome: SessionOutcome.completed,
    violationCount: violations,
    callExemptionCount: 0,
  );
}

void main() {
  group('startOfWeek', () {
    test('returns the preceding Sunday at midnight', () {
      // 2025-06-11 is a Wednesday.
      expect(startOfWeek(DateTime(2025, 6, 11, 15, 30)), DateTime(2025, 6, 8));
    });

    test('a Sunday is its own week start', () {
      expect(startOfWeek(DateTime(2025, 6, 8, 23, 59)), DateTime(2025, 6, 8));
    });

    test('a Saturday belongs to the week that started six days earlier', () {
      expect(startOfWeek(DateTime(2025, 6, 14)), DateTime(2025, 6, 8));
    });
  });

  group('summarizeWeek', () {
    final weekStart = DateTime(2025, 6, 8);

    test('buckets focused time by day and ignores other weeks', () {
      final summary = summarizeWeek([
        _record(DateTime(2025, 6, 7, 10), 99), // previous Saturday
        _record(DateTime(2025, 6, 8, 9), 25), // Sunday
        _record(DateTime(2025, 6, 11, 9), 25), // Wednesday
        _record(DateTime(2025, 6, 11, 14), 15, violations: 2), // Wednesday
        _record(DateTime(2025, 6, 15, 9), 99), // next Sunday
      ], weekStart);

      expect(summary.dailyFocused[0], const Duration(minutes: 25));
      expect(summary.dailyFocused[3], const Duration(minutes: 40));
      expect(summary.dailyFocused[6], Duration.zero);
      expect(summary.sessionCount, 3);
      expect(summary.violationCount, 2);
      expect(summary.totalFocused, const Duration(minutes: 65));
      expect(summary.averageSessionLength, const Duration(minutes: 65) ~/ 3);
    });

    test('an empty week has zero everything', () {
      final summary = summarizeWeek(const [], weekStart);
      expect(summary.dailyFocused, hasLength(7));
      expect(summary.totalFocused, Duration.zero);
      expect(summary.averageSessionLength, Duration.zero);
    });
  });

  group('percentChange', () {
    test('is null without a previous value', () {
      expect(percentChange(5, 0), isNull);
    });

    test('rounds to whole percent', () {
      expect(percentChange(15, 10), 50);
      expect(percentChange(5, 10), -50);
      expect(percentChange(10, 10), 0);
    });
  });
}
