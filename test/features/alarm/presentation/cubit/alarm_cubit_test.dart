import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:untitled5/features/alarm/domain/config/alarm_config.dart';
import 'package:untitled5/features/alarm/presentation/cubit/alarm_cubit.dart';
import 'package:untitled5/features/focus_session/domain/entities/focus_session_status.dart';
import 'package:untitled5/features/focus_session/presentation/cubit/focus_session_cubit.dart';
import 'package:untitled5/features/physical_state/domain/entities/physical_state.dart';
import 'package:untitled5/features/physical_state/domain/entities/physical_state_reading.dart';

import '../../../background_execution/fake_foreground_service_controller.dart';
import '../../../call_state/fake_call_state_repository.dart';
import '../../../physical_state/fake_physical_state_repository.dart';
import '../../fake_alarm_player.dart';

void main() {
  const tick = Duration(seconds: 1);

  group('AlarmCubit', () {
    test('starts idle and never plays while no session is running', () {
      final repository = FakePhysicalStateRepository();
      final callRepository = FakeCallStateRepository();
      final foregroundServiceController = FakeForegroundServiceController();
      final sessionCubit = FocusSessionCubit(
        repository,
        callRepository,
        foregroundServiceController,
        tickInterval: tick,
      );
      final player = FakeAlarmPlayer();
      final alarmCubit = AlarmCubit(player, sessionCubit);
      addTearDown(alarmCubit.close);
      addTearDown(sessionCubit.close);
      addTearDown(repository.dispose);
      addTearDown(callRepository.dispose);

      expect(alarmCubit.state, AlarmPlayState.idle);
      expect(player.startCount, 0);
    });

    test(
      'starts playing the moment the session is interrupted by a violation',
      () {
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
          final player = FakeAlarmPlayer();
          final alarmCubit = AlarmCubit(player, sessionCubit);
          addTearDown(alarmCubit.close);
          addTearDown(sessionCubit.close);

          sessionCubit.startSession(const Duration(minutes: 1));
          repository.controller.add(
            const PhysicalStateReading(state: PhysicalState.faceDown),
          );
          async.flushMicrotasks();

          repository.controller.add(
            const PhysicalStateReading(state: PhysicalState.pickupCandidate),
          );
          async.flushMicrotasks();

          expect(sessionCubit.state.status, FocusSessionStatus.interrupted);
          expect(alarmCubit.state, AlarmPlayState.playing);
          expect(player.startCount, 1);
          expect(player.isPlaying, isTrue);
        });
      },
    );

    test(
      'stops the moment the phone is placed back down and the session resumes',
      () {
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
          final player = FakeAlarmPlayer();
          final alarmCubit = AlarmCubit(player, sessionCubit);
          addTearDown(alarmCubit.close);
          addTearDown(sessionCubit.close);

          sessionCubit.startSession(const Duration(minutes: 1));
          repository.controller.add(
            const PhysicalStateReading(state: PhysicalState.faceDown),
          );
          async.flushMicrotasks();
          repository.controller.add(
            const PhysicalStateReading(state: PhysicalState.pickupCandidate),
          );
          async.flushMicrotasks();
          expect(alarmCubit.state, AlarmPlayState.playing);

          repository.controller.add(
            const PhysicalStateReading(state: PhysicalState.faceDown),
          );
          async.flushMicrotasks();

          expect(sessionCubit.state.status, FocusSessionStatus.active);
          expect(alarmCubit.state, AlarmPlayState.idle);
          expect(player.isPlaying, isFalse);
        });
      },
    );

    test('stops if the session is ended while interrupted', () {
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
        final player = FakeAlarmPlayer();
        final alarmCubit = AlarmCubit(player, sessionCubit);
        addTearDown(alarmCubit.close);
        addTearDown(sessionCubit.close);

        sessionCubit.startSession(const Duration(minutes: 1));
        repository.controller.add(
          const PhysicalStateReading(state: PhysicalState.faceDown),
        );
        async.flushMicrotasks();
        repository.controller.add(
          const PhysicalStateReading(state: PhysicalState.pickupCandidate),
        );
        async.flushMicrotasks();
        expect(alarmCubit.state, AlarmPlayState.playing);

        sessionCubit.endSession();
        async.flushMicrotasks();

        expect(alarmCubit.state, AlarmPlayState.idle);
        expect(player.isPlaying, isFalse);
      });
    });

    test(
      'auto-stops after maxDuration even if the session stays interrupted',
      () {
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
          final player = FakeAlarmPlayer();
          final alarmCubit = AlarmCubit(player, sessionCubit);
          addTearDown(alarmCubit.close);
          addTearDown(sessionCubit.close);

          sessionCubit.startSession(const Duration(minutes: 5));
          repository.controller.add(
            const PhysicalStateReading(state: PhysicalState.faceDown),
          );
          async.flushMicrotasks();
          repository.controller.add(
            const PhysicalStateReading(state: PhysicalState.pickupCandidate),
          );
          async.flushMicrotasks();
          expect(alarmCubit.state, AlarmPlayState.playing);

          async.elapse(AlarmConfig.maxDuration);

          expect(alarmCubit.state, AlarmPlayState.idle);
          expect(player.isPlaying, isFalse);
          // The session itself is still interrupted — only the alarm gave up.
          expect(sessionCubit.state.status, FocusSessionStatus.interrupted);
        });
      },
    );

    test(
      'a second, later violation plays the alarm again from a fresh cycle',
      () {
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
          final player = FakeAlarmPlayer();
          final alarmCubit = AlarmCubit(player, sessionCubit);
          addTearDown(alarmCubit.close);
          addTearDown(sessionCubit.close);

          sessionCubit.startSession(const Duration(minutes: 1));
          repository.controller.add(
            const PhysicalStateReading(state: PhysicalState.faceDown),
          );
          async.flushMicrotasks();

          repository.controller.add(
            const PhysicalStateReading(state: PhysicalState.pickupCandidate),
          );
          async.flushMicrotasks();
          repository.controller.add(
            const PhysicalStateReading(state: PhysicalState.faceDown),
          );
          async.flushMicrotasks();
          expect(player.startCount, 1);

          repository.controller.add(
            const PhysicalStateReading(state: PhysicalState.faceUp),
          );
          async.flushMicrotasks();

          expect(alarmCubit.state, AlarmPlayState.playing);
          expect(player.startCount, 2);
        });
      },
    );

    test(
      'ticking remaining time while active never calls the player at all',
      () {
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
          final player = FakeAlarmPlayer();
          final alarmCubit = AlarmCubit(player, sessionCubit);
          addTearDown(alarmCubit.close);
          addTearDown(sessionCubit.close);

          sessionCubit.startSession(const Duration(minutes: 1));
          repository.controller.add(
            const PhysicalStateReading(state: PhysicalState.faceDown),
          );
          async.flushMicrotasks();

          async.elapse(const Duration(seconds: 10));

          // 10 ticks of FocusSessionState (status unchanged at `active`,
          // only `remaining` changing) must never reach the player — it was
          // never playing, so there is nothing to (redundantly) stop.
          expect(player.startCount, 0);
          expect(player.stopCount, 0);
        });
      },
    );

    test('close() stops a currently-playing alarm', () {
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
        final player = FakeAlarmPlayer();
        final alarmCubit = AlarmCubit(player, sessionCubit);
        addTearDown(sessionCubit.close);

        sessionCubit.startSession(const Duration(minutes: 1));
        repository.controller.add(
          const PhysicalStateReading(state: PhysicalState.faceDown),
        );
        async.flushMicrotasks();
        repository.controller.add(
          const PhysicalStateReading(state: PhysicalState.pickupCandidate),
        );
        async.flushMicrotasks();
        expect(player.isPlaying, isTrue);

        alarmCubit.close();

        expect(player.isPlaying, isFalse);
      });
    });
  });
}
