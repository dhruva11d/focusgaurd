import 'package:flutter_test/flutter_test.dart';
import 'package:untitled5/features/session_history/domain/entities/session_outcome.dart';
import 'package:untitled5/features/session_history/domain/entities/session_record.dart';
import 'package:untitled5/features/session_history/presentation/cubit/session_history_cubit.dart';
import 'package:untitled5/features/session_history/presentation/cubit/session_history_state.dart';

import '../../fake_session_history_repository.dart';

SessionRecord _recordAt(DateTime startedAt, {Duration focusedDuration = const Duration(minutes: 10)}) {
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
  group('SessionHistoryCubit', () {
    test('loads persisted records on construction and reaches loaded status', () async {
      final repository = FakeSessionHistoryRepository()..stored.add(_recordAt(DateTime(2026, 1, 1)));
      final cubit = SessionHistoryCubit(repository, now: () => DateTime(2026, 1, 1));
      addTearDown(cubit.close);

      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.status, SessionHistoryStatus.loaded);
      expect(cubit.state.records, hasLength(1));
    });

    test('starts in loading status before the repository resolves', () {
      final repository = FakeSessionHistoryRepository();
      final cubit = SessionHistoryCubit(repository);
      addTearDown(cubit.close);

      expect(cubit.state.status, SessionHistoryStatus.loading);
    });

    test('computes stats from the loaded records', () async {
      final repository = FakeSessionHistoryRepository()
        ..stored.addAll([
          _recordAt(DateTime(2026, 1, 1), focusedDuration: const Duration(minutes: 10)),
          _recordAt(DateTime(2026, 1, 2), focusedDuration: const Duration(minutes: 20)),
        ]);
      final cubit = SessionHistoryCubit(repository, now: () => DateTime(2026, 1, 2));
      addTearDown(cubit.close);

      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.stats.totalSessions, 2);
      expect(cubit.state.stats.totalFocusedDuration, const Duration(minutes: 30));
    });

    test('todayFocusedDuration uses the injected clock, not the real one', () async {
      final today = DateTime(2026, 5, 10);
      final repository = FakeSessionHistoryRepository()
        ..stored.addAll([
          _recordAt(DateTime(2026, 5, 10, 9), focusedDuration: const Duration(minutes: 15)),
          _recordAt(DateTime(2026, 5, 9), focusedDuration: const Duration(minutes: 100)),
        ]);
      final cubit = SessionHistoryCubit(repository, now: () => today);
      addTearDown(cubit.close);

      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.todayFocusedDuration, const Duration(minutes: 15));
    });

    test('a repository failure still reaches loaded status with an empty history, not stuck loading', () async {
      final repository = FakeSessionHistoryRepository()..errorToThrowOnGetAll = Exception('storage unavailable');
      final cubit = SessionHistoryCubit(repository);
      addTearDown(cubit.close);

      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.status, SessionHistoryStatus.loaded);
      expect(cubit.state.records, isEmpty);
    });

    test('load() can be called again to refresh from the repository', () async {
      final repository = FakeSessionHistoryRepository();
      final cubit = SessionHistoryCubit(repository);
      addTearDown(cubit.close);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.records, isEmpty);

      repository.stored.add(_recordAt(DateTime(2026, 1, 1)));
      await cubit.load();

      expect(cubit.state.records, hasLength(1));
    });
  });
}
