import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:untitled5/features/session_history/data/repositories/shared_preferences_session_history_repository.dart';
import 'package:untitled5/features/session_history/domain/entities/session_outcome.dart';
import 'package:untitled5/features/session_history/domain/entities/session_record.dart';

SessionRecord _record({int violationCount = 0, int callExemptionCount = 0}) {
  return SessionRecord(
    startedAt: DateTime(2026, 6, 1, 8, 30),
    totalDuration: const Duration(minutes: 25),
    focusedDuration: const Duration(minutes: 20),
    outcome: SessionOutcome.completed,
    violationCount: violationCount,
    callExemptionCount: callExemptionCount,
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('SharedPreferencesSessionHistoryRepository', () {
    test('getAll() on empty storage returns an empty list', () async {
      final repository = SharedPreferencesSessionHistoryRepository();

      expect(await repository.getAll(), isEmpty);
    });

    test('a recorded session round-trips through getAll() with every field intact', () async {
      final repository = SharedPreferencesSessionHistoryRepository();
      final record = _record(violationCount: 2, callExemptionCount: 1);

      await repository.record(record);
      final all = await repository.getAll();

      expect(all, [record]);
    });

    test('records accumulate in order across multiple calls', () async {
      final repository = SharedPreferencesSessionHistoryRepository();
      final first = _record(violationCount: 0);
      final second = _record(violationCount: 1);

      await repository.record(first);
      await repository.record(second);

      expect(await repository.getAll(), [first, second]);
    });

    test('persists across repository instances (genuinely durable, not in-memory only)', () async {
      final writer = SharedPreferencesSessionHistoryRepository();
      await writer.record(_record());

      final reader = SharedPreferencesSessionHistoryRepository();
      expect(await reader.getAll(), hasLength(1));
    });

    test('a malformed stored entry is skipped rather than corrupting the whole list', () async {
      SharedPreferences.setMockInitialValues({
        'session_history.records': '[{"not": "a valid record"}]',
      });
      final repository = SharedPreferencesSessionHistoryRepository();

      expect(await repository.getAll(), isEmpty);
    });

    test('completely invalid JSON in storage degrades to an empty list rather than throwing', () async {
      SharedPreferences.setMockInitialValues({'session_history.records': 'not json at all'});
      final repository = SharedPreferencesSessionHistoryRepository();

      expect(await repository.getAll(), isEmpty);
    });
  });
}
