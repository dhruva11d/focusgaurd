import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:untitled5/core/error/app_failure.dart';
import 'package:untitled5/core/error/result.dart';
import 'package:untitled5/features/community/domain/entities/participant_session_state.dart';
import 'package:untitled5/features/community/presentation/cubit/community_focus_monitor_cubit.dart';
import 'package:untitled5/features/community/presentation/cubit/participant_state_publisher.dart';
import 'package:untitled5/features/physical_state/domain/entities/physical_state.dart';
import 'package:untitled5/features/physical_state/domain/entities/physical_state_reading.dart';

import '../../../alarm/fake_alarm_player.dart';
import '../../../call_state/fake_call_state_repository.dart';
import '../../../physical_state/fake_physical_state_repository.dart';
import '../../fake_community_session_repository.dart';

/// Plain `test()` + `fakeAsync`, matching `alarm_cubit_test.dart`'s
/// pattern — deliberately not `testWidgets`. See
/// `participant_state_publisher.dart`'s doc comment and
/// `community_session_monitor_display_test.dart`'s "Update, Phase 8" note
/// for why: everything here is constructed inside the `fakeAsync`
/// closure, not `setUp()`, which is what makes `async.flushMicrotasks()`
/// actually see the Cubit's stream events.
void main() {
  group('ParticipantStatePublisher', () {
    test('publishes secured with securedAt once placement completes', () {
      fakeAsync((async) {
        final physicalStateRepository = FakePhysicalStateRepository();
        final callStateRepository = FakeCallStateRepository();
        final alarmPlayer = FakeAlarmPlayer();
        final monitorCubit = CommunityFocusMonitorCubit(physicalStateRepository, callStateRepository, alarmPlayer);
        final repository = FakeCommunitySessionRepository();
        final publisher = ParticipantStatePublisher(
          monitorCubit: monitorCubit,
          repository: repository,
          communitySessionId: 'session-1',
          userId: 'participant-1',
        );
        addTearDown(publisher.dispose);
        addTearDown(monitorCubit.close);
        addTearDown(physicalStateRepository.dispose);
        addTearDown(callStateRepository.dispose);

        physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
        async.flushMicrotasks();

        // The Cubit emits twice on placement (waitingForPlacement ->
        // arming -> secured) — both are real transitions, so both get
        // published; only the final one matters here.
        expect(repository.updateParticipantStateCalls, hasLength(2));
        final last = repository.updateParticipantStateCalls.last;
        expect(last.state, ParticipantSessionState.secured);
        expect(last.securedAt, isNotNull);
        expect(last.violationCount, 0);
      });
    });

    test('publishes violation with the updated violation count, without resending securedAt', () {
      fakeAsync((async) {
        final physicalStateRepository = FakePhysicalStateRepository();
        final callStateRepository = FakeCallStateRepository();
        final alarmPlayer = FakeAlarmPlayer();
        final monitorCubit = CommunityFocusMonitorCubit(physicalStateRepository, callStateRepository, alarmPlayer);
        final repository = FakeCommunitySessionRepository();
        final publisher = ParticipantStatePublisher(
          monitorCubit: monitorCubit,
          repository: repository,
          communitySessionId: 'session-1',
          userId: 'participant-1',
        );
        addTearDown(publisher.dispose);
        addTearDown(monitorCubit.close);
        addTearDown(physicalStateRepository.dispose);
        addTearDown(callStateRepository.dispose);

        physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
        async.flushMicrotasks();
        physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.pickupCandidate));
        async.flushMicrotasks();

        final last = repository.updateParticipantStateCalls.last;
        expect(last.state, ParticipantSessionState.violation);
        expect(last.violationCount, 1);
        expect(last.securedAt, isNull);
      });
    });

    test('a second, later violation republishes with the incremented count', () {
      fakeAsync((async) {
        final physicalStateRepository = FakePhysicalStateRepository();
        final callStateRepository = FakeCallStateRepository();
        final alarmPlayer = FakeAlarmPlayer();
        final monitorCubit = CommunityFocusMonitorCubit(physicalStateRepository, callStateRepository, alarmPlayer);
        final repository = FakeCommunitySessionRepository();
        final publisher = ParticipantStatePublisher(
          monitorCubit: monitorCubit,
          repository: repository,
          communitySessionId: 'session-1',
          userId: 'participant-1',
        );
        addTearDown(publisher.dispose);
        addTearDown(monitorCubit.close);
        addTearDown(physicalStateRepository.dispose);
        addTearDown(callStateRepository.dispose);

        physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
        async.flushMicrotasks();
        physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.pickupCandidate));
        async.flushMicrotasks();
        physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
        async.flushMicrotasks();
        physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.pickupCandidate));
        async.flushMicrotasks();

        final last = repository.updateParticipantStateCalls.last;
        expect(last.state, ParticipantSessionState.violation);
        expect(last.violationCount, 2);
      });
    });

    test('does not publish anything before the monitor status actually changes', () {
      fakeAsync((async) {
        final physicalStateRepository = FakePhysicalStateRepository();
        final callStateRepository = FakeCallStateRepository();
        final alarmPlayer = FakeAlarmPlayer();
        final monitorCubit = CommunityFocusMonitorCubit(physicalStateRepository, callStateRepository, alarmPlayer);
        final repository = FakeCommunitySessionRepository();
        final publisher = ParticipantStatePublisher(
          monitorCubit: monitorCubit,
          repository: repository,
          communitySessionId: 'session-1',
          userId: 'participant-1',
        );
        addTearDown(publisher.dispose);
        addTearDown(monitorCubit.close);
        addTearDown(physicalStateRepository.dispose);
        addTearDown(callStateRepository.dispose);

        // A reading that doesn't cross a status boundary (still
        // waitingForPlacement) must not publish anything.
        physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.stable));
        async.flushMicrotasks();

        expect(repository.updateParticipantStateCalls, isEmpty);
      });
    });

    test('dispose() stops further publishing', () {
      fakeAsync((async) {
        final physicalStateRepository = FakePhysicalStateRepository();
        final callStateRepository = FakeCallStateRepository();
        final alarmPlayer = FakeAlarmPlayer();
        final monitorCubit = CommunityFocusMonitorCubit(physicalStateRepository, callStateRepository, alarmPlayer);
        final repository = FakeCommunitySessionRepository();
        final publisher = ParticipantStatePublisher(
          monitorCubit: monitorCubit,
          repository: repository,
          communitySessionId: 'session-1',
          userId: 'participant-1',
        );
        addTearDown(monitorCubit.close);
        addTearDown(physicalStateRepository.dispose);
        addTearDown(callStateRepository.dispose);

        publisher.dispose();

        physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
        async.flushMicrotasks();

        expect(repository.updateParticipantStateCalls, isEmpty);
      });
    });

    test('publishCompletion publishes completed with completedAt exactly once', () {
      fakeAsync((async) {
        final physicalStateRepository = FakePhysicalStateRepository();
        final callStateRepository = FakeCallStateRepository();
        final alarmPlayer = FakeAlarmPlayer();
        final monitorCubit = CommunityFocusMonitorCubit(physicalStateRepository, callStateRepository, alarmPlayer);
        final repository = FakeCommunitySessionRepository();
        final publisher = ParticipantStatePublisher(
          monitorCubit: monitorCubit,
          repository: repository,
          communitySessionId: 'session-1',
          userId: 'participant-1',
        );
        addTearDown(publisher.dispose);
        addTearDown(monitorCubit.close);
        addTearDown(physicalStateRepository.dispose);
        addTearDown(callStateRepository.dispose);

        publisher.publishCompletion(violationCount: 3);
        publisher.publishCompletion(violationCount: 3);
        async.flushMicrotasks();

        final completions = repository.updateParticipantStateCalls
            .where((c) => c.state == ParticipantSessionState.completed)
            .toList();
        expect(completions, hasLength(1));
        expect(completions.single.completedAt, isNotNull);
        expect(completions.single.violationCount, 3);
      });
    });

    test('retries a failing write up to maxAttempts, then gives up silently', () {
      fakeAsync((async) {
        final physicalStateRepository = FakePhysicalStateRepository();
        final callStateRepository = FakeCallStateRepository();
        final alarmPlayer = FakeAlarmPlayer();
        final monitorCubit = CommunityFocusMonitorCubit(physicalStateRepository, callStateRepository, alarmPlayer);
        final repository = FakeCommunitySessionRepository();
        final publisher = ParticipantStatePublisher(
          monitorCubit: monitorCubit,
          repository: repository,
          communitySessionId: 'session-1',
          userId: 'participant-1',
          maxAttempts: 3,
          retryDelay: const Duration(milliseconds: 10),
        );
        addTearDown(publisher.dispose);
        addTearDown(monitorCubit.close);
        addTearDown(physicalStateRepository.dispose);
        addTearDown(callStateRepository.dispose);

        // Secure first, while writes still succeed by default.
        physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
        async.flushMicrotasks();

        // Now every write fails — the upcoming violation write should
        // retry up to maxAttempts times, then give up.
        repository.updateParticipantStateResult = ({
          required communitySessionId,
          required userId,
          required state,
          violationCount,
          securedAt,
          completedAt,
        }) => const Result.failure(NetworkFailure('offline'));

        physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.pickupCandidate));
        async.flushMicrotasks();
        async.elapse(const Duration(milliseconds: 10));
        async.elapse(const Duration(milliseconds: 10));
        async.elapse(const Duration(milliseconds: 10));

        final violationAttempts = repository.updateParticipantStateCalls
            .where((c) => c.state == ParticipantSessionState.violation)
            .toList();
        expect(violationAttempts, hasLength(3));
      });
    });

    test('succeeds on a later retry attempt without exhausting maxAttempts', () {
      fakeAsync((async) {
        final physicalStateRepository = FakePhysicalStateRepository();
        final callStateRepository = FakeCallStateRepository();
        final alarmPlayer = FakeAlarmPlayer();
        final monitorCubit = CommunityFocusMonitorCubit(physicalStateRepository, callStateRepository, alarmPlayer);
        final repository = FakeCommunitySessionRepository();
        final publisher = ParticipantStatePublisher(
          monitorCubit: monitorCubit,
          repository: repository,
          communitySessionId: 'session-1',
          userId: 'participant-1',
          maxAttempts: 3,
          retryDelay: const Duration(milliseconds: 10),
        );
        addTearDown(publisher.dispose);
        addTearDown(monitorCubit.close);
        addTearDown(physicalStateRepository.dispose);
        addTearDown(callStateRepository.dispose);

        physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
        async.flushMicrotasks();

        var callCount = 0;
        repository.updateParticipantStateResult = ({
          required communitySessionId,
          required userId,
          required state,
          violationCount,
          securedAt,
          completedAt,
        }) {
          callCount++;
          return callCount == 1 ? const Result.failure(NetworkFailure('offline')) : const Result.success(null);
        };

        physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.pickupCandidate));
        async.flushMicrotasks();
        async.elapse(const Duration(milliseconds: 10));

        final violationAttempts = repository.updateParticipantStateCalls
            .where((c) => c.state == ParticipantSessionState.violation)
            .toList();
        // One failed attempt, one successful retry — never reaches a third.
        expect(violationAttempts, hasLength(2));
      });
    });

    test('a stale retry from an older write never lands after a newer write already succeeded', () {
      fakeAsync((async) {
        final physicalStateRepository = FakePhysicalStateRepository();
        final callStateRepository = FakeCallStateRepository();
        final alarmPlayer = FakeAlarmPlayer();
        final monitorCubit = CommunityFocusMonitorCubit(physicalStateRepository, callStateRepository, alarmPlayer);
        final repository = FakeCommunitySessionRepository();
        final publisher = ParticipantStatePublisher(
          monitorCubit: monitorCubit,
          repository: repository,
          communitySessionId: 'session-1',
          userId: 'participant-1',
          maxAttempts: 3,
          retryDelay: const Duration(milliseconds: 50),
        );
        addTearDown(publisher.dispose);
        addTearDown(monitorCubit.close);
        addTearDown(physicalStateRepository.dispose);
        addTearDown(callStateRepository.dispose);

        physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
        async.flushMicrotasks();

        // The violation write fails and is now waiting `retryDelay`
        // before its second attempt.
        repository.updateParticipantStateResult = ({
          required communitySessionId,
          required userId,
          required state,
          violationCount,
          securedAt,
          completedAt,
        }) => const Result.failure(NetworkFailure('offline'));
        physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.pickupCandidate));
        async.flushMicrotasks();

        // Before that retry fires, the phone is placed back down —
        // a newer write starts and (this time) succeeds immediately.
        repository.updateParticipantStateResult = null; // back to default success
        physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
        async.flushMicrotasks();

        final callsBeforeStaleRetryWindow = repository.updateParticipantStateCalls.length;

        // Now let the stale violation retry's delay elapse. It must not
        // make another call — the generation guard should abandon it.
        async.elapse(const Duration(milliseconds: 50));

        expect(repository.updateParticipantStateCalls, hasLength(callsBeforeStaleRetryWindow));
        expect(repository.updateParticipantStateCalls.last.state, ParticipantSessionState.secured);
      });
    });

    test('publishCompletion also retries on failure', () {
      fakeAsync((async) {
        final physicalStateRepository = FakePhysicalStateRepository();
        final callStateRepository = FakeCallStateRepository();
        final alarmPlayer = FakeAlarmPlayer();
        final monitorCubit = CommunityFocusMonitorCubit(physicalStateRepository, callStateRepository, alarmPlayer);
        final repository = FakeCommunitySessionRepository();
        final publisher = ParticipantStatePublisher(
          monitorCubit: monitorCubit,
          repository: repository,
          communitySessionId: 'session-1',
          userId: 'participant-1',
          maxAttempts: 2,
          retryDelay: const Duration(milliseconds: 10),
        );
        addTearDown(publisher.dispose);
        addTearDown(monitorCubit.close);
        addTearDown(physicalStateRepository.dispose);
        addTearDown(callStateRepository.dispose);

        repository.updateParticipantStateResult = ({
          required communitySessionId,
          required userId,
          required state,
          violationCount,
          securedAt,
          completedAt,
        }) => const Result.failure(NetworkFailure('offline'));

        publisher.publishCompletion(violationCount: 0);
        async.flushMicrotasks();
        async.elapse(const Duration(milliseconds: 10));

        final completions = repository.updateParticipantStateCalls
            .where((c) => c.state == ParticipantSessionState.completed)
            .toList();
        expect(completions, hasLength(2));
      });
    });
  });
}
