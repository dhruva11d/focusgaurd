import 'package:flutter_test/flutter_test.dart';
import 'package:untitled5/features/session_history/domain/entities/session_outcome.dart';
import 'package:untitled5/features/session_history/domain/entities/session_record.dart';
import 'package:untitled5/features/session_history/domain/services/today_focused_duration.dart';

SessionRecord _recordAt(DateTime startedAt, Duration focusedDuration) {
  return SessionRecord(
    startedAt: startedAt,
    totalDuration: focusedDuration,
    focusedDuration: focusedDuration,
    outcome: SessionOutcome.completed,
    violationCount: 0,
    callExemptionCount: 0,
  );
}

void main() {
  group('totalFocusedDurationOn', () {
    test('sums only records started on the given calendar day', () {
      final today = DateTime(2026, 3, 15);
      final records = [
        _recordAt(DateTime(2026, 3, 15, 9), const Duration(minutes: 10)),
        _recordAt(DateTime(2026, 3, 15, 20, 30), const Duration(minutes: 5)),
        _recordAt(DateTime(2026, 3, 14, 23, 59), const Duration(minutes: 100)), // yesterday, late
        _recordAt(DateTime(2026, 3, 16, 0, 1), const Duration(minutes: 100)), // tomorrow, early
      ];

      expect(totalFocusedDurationOn(records, today), const Duration(minutes: 15));
    });

    test('returns zero when there are no records for that day', () {
      final records = [_recordAt(DateTime(2026, 1, 1), const Duration(minutes: 10))];

      expect(totalFocusedDurationOn(records, DateTime(2026, 3, 15)), Duration.zero);
    });

    test('returns zero for an empty record list', () {
      expect(totalFocusedDurationOn(const [], DateTime(2026, 3, 15)), Duration.zero);
    });
  });
}
