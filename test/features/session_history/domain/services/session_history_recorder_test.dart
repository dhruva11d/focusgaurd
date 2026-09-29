import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:untitled5/features/focus_session/presentation/cubit/focus_session_cubit.dart';
import 'package:untitled5/features/physical_state/domain/entities/physical_state.dart';
import 'package:untitled5/features/physical_state/domain/entities/physical_state_reading.dart';
import 'package:untitled5/features/session_history/domain/entities/session_outcome.dart';
import 'package:untitled5/features/session_history/domain/services/session_history_recorder.dart';

import '../../../background_execution/fake_foreground_service_controller.dart';
import '../../../call_state/fake_call_state_repository.dart';
import '../../../physical_state/fake_physical_state_repository.dart';
import '../../fake_session_history_repository.dart';

void main() {
  const tick = Duration(seconds: 1);

  group('SessionHistoryRecorder', () {
    test('a completed session is persisted with outcome, duration, violations and call exemptions', () {
      fakeAsync((async) {
        final repository = FakePhysicalStateRepository();
        final callRepository = FakeCallStateRepository();
        final foregroundServiceController = FakeForegroundServiceController();
        final sessionCubit = FocusSessionCubit(
          repository,
          callRepository,
          foregroundServiceController,
          tickInterval: tick,
        );
        final historyRepository = FakeSessionHistoryRepository();
        final recorder = SessionHistoryRecorder(sessionCubit, historyRepository);
        addTearDown(recorder.dispose);
        addTearDown(sessionCubit.close);

        sessionCubit.startSession(const Duration(seconds: 3));
        repository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 3));
        async.flushMicrotasks();

        expect(historyRepository.stored, hasLength(1));
        final record = historyRepository.stored.single;
        expect(record.outcome, SessionOutcome.completed);
        expect(record.totalDuration, const Duration(seconds: 3));
        expect(record.focusedDuration, const Duration(seconds: 3));
        expect(record.violationCount, 0);
        expect(record.callExemptionCount, 0);
      });
    });

    test('a session ended early is persisted as cancelled, with focusedDuration less than totalDuration', () {
      fakeAsync((async) {
        final repository = FakePhysicalStateRepository();
        final callRepository = FakeCallStateRepository();
        final foregroundServiceController = FakeForegroundServiceController();
        final sessionCubit = FocusSessionCubit(
          repository,
          callRepository,
          foregroundServiceController,
          tickInterval: tick,
        );
        final historyRepository = FakeSessionHistoryRepository();
        final recorder = SessionHistoryRecorder(sessionCubit, historyRepository);
        addTearDown(recorder.dispose);
        addTearDown(sessionCubit.close);

        sessionCubit.startSession(const Duration(minutes: 1));
        repository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 20));
        sessionCubit.endSession();
        async.flushMicrotasks();

        expect(historyRepository.stored, hasLength(1));
        final record = historyRepository.stored.single;
        expect(record.outcome, SessionOutcome.cancelled);
        expect(record.totalDuration, const Duration(minutes: 1));
        expect(record.focusedDuration, const Duration(seconds: 20));
      });
    });

    test('a violation that recovers is reflected in the eventual record, but records nothing until the session ends', () {
      fakeAsync((async) {
        final repository = FakePhysicalStateRepository();
        final callRepository = FakeCallStateRepository();
        final foregroundServiceController = FakeForegroundServiceController();
        final sessionCubit = FocusSessionCubit(
          repository,
          callRepository,
          foregroundServiceController,
          tickInterval: tick,
        );
        final historyRepository = FakeSessionHistoryRepository();
        final recorder = SessionHistoryRecorder(sessionCubit, historyRepository);
        addTearDown(recorder.dispose);
        addTearDown(sessionCubit.close);

        sessionCubit.startSession(const Duration(minutes: 1));
        repository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
        async.flushMicrotasks();

        repository.controller.add(const PhysicalStateReading(state: PhysicalState.pickupCandidate));
        async.flushMicrotasks();
        expect(historyRepository.stored, isEmpty); // interrupted is not terminal — nothing recorded yet

        repository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
        async.flushMicrotasks();
        sessionCubit.endSession();
        async.flushMicrotasks();

        expect(historyRepository.stored, hasLength(1));
        expect(historyRepository.stored.single.violationCount, 1);
      });
    });

    test('multiple sessions each produce their own record, in order', () {
      fakeAsync((async) {
        final repository = FakePhysicalStateRepository();
        final callRepository = FakeCallStateRepository();
        final foregroundServiceController = FakeForegroundServiceController();
        final sessionCubit = FocusSessionCubit(
          repository,
          callRepository,
          foregroundServiceController,
          tickInterval: tick,
        );
        final historyRepository = FakeSessionHistoryRepository();
        final recorder = SessionHistoryRecorder(sessionCubit, historyRepository);
        addTearDown(recorder.dispose);
        addTearDown(sessionCubit.close);

        sessionCubit.startSession(const Duration(seconds: 2));
        repository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 2));
        async.flushMicrotasks();

        sessionCubit.startSession(const Duration(seconds: 5));
        repository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
        async.flushMicrotasks();
        sessionCubit.endSession();
        async.flushMicrotasks();

        expect(historyRepository.stored, hasLength(2));
        expect(historyRepository.stored[0].outcome, SessionOutcome.completed);
        expect(historyRepository.stored[1].outcome, SessionOutcome.cancelled);
      });
    });

    test('dispose() stops recording further session endings', () {
      fakeAsync((async) {
        final repository = FakePhysicalStateRepository();
        final callRepository = FakeCallStateRepository();
        final foregroundServiceController = FakeForegroundServiceController();
        final sessionCubit = FocusSessionCubit(
          repository,
          callRepository,
          foregroundServiceController,
          tickInterval: tick,
        );
        final historyRepository = FakeSessionHistoryRepository();
        final recorder = SessionHistoryRecorder(sessionCubit, historyRepository);
        addTearDown(sessionCubit.close);

        recorder.dispose();

        sessionCubit.startSession(const Duration(minutes: 1));
        sessionCubit.endSession();
        async.flushMicrotasks();

        expect(historyRepository.stored, isEmpty);
      });
    });
  });
}
