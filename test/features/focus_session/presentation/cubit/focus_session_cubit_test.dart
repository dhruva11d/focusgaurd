import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:untitled5/core/error/app_failure.dart';
import 'package:untitled5/core/error/result.dart';
import 'package:untitled5/features/call_state/domain/entities/call_state.dart';
import 'package:untitled5/features/focus_session/domain/entities/focus_session_status.dart';
import 'package:untitled5/features/focus_session/presentation/cubit/focus_session_cubit.dart';
import 'package:untitled5/features/physical_state/domain/entities/physical_state.dart';
import 'package:untitled5/features/physical_state/domain/entities/physical_state_reading.dart';

import '../../../background_execution/fake_foreground_service_controller.dart';
import '../../../call_state/fake_call_state_repository.dart';
import '../../../physical_state/fake_physical_state_repository.dart';

void main() {
  const tick = Duration(seconds: 1);

  group('FocusSessionCubit', () {
    test('initial state is idle with zero duration', () {
      final repository = FakePhysicalStateRepository();
      final callRepository = FakeCallStateRepository();
      final foregroundServiceController = FakeForegroundServiceController();
      final cubit = FocusSessionCubit(
        repository,
        callRepository,
        foregroundServiceController,
        tickInterval: tick,
      );
      addTearDown(cubit.close);
      addTearDown(repository.dispose);
      addTearDown(callRepository.dispose);

      expect(cubit.state.status, FocusSessionStatus.idle);
    });

    test(
      'startSession moves to waitingForPlacement with the chosen duration',
      () {
        final repository = FakePhysicalStateRepository();
        final callRepository = FakeCallStateRepository();
        final foregroundServiceController = FakeForegroundServiceController();
        final cubit = FocusSessionCubit(
          repository,
          callRepository,
          foregroundServiceController,
          tickInterval: tick,
        );
        addTearDown(cubit.close);
        addTearDown(repository.dispose);
        addTearDown(callRepository.dispose);

        cubit.startSession(const Duration(minutes: 25));

        expect(cubit.state.status, FocusSessionStatus.waitingForPlacement);
        expect(cubit.state.totalDuration, const Duration(minutes: 25));
        expect(cubit.state.remaining, const Duration(minutes: 25));
      },
    );

    test('startSession is ignored while a session is already running', () {
      final repository = FakePhysicalStateRepository();
      final callRepository = FakeCallStateRepository();
      final foregroundServiceController = FakeForegroundServiceController();
      final cubit = FocusSessionCubit(
        repository,
        callRepository,
        foregroundServiceController,
        tickInterval: tick,
      );
      addTearDown(cubit.close);
      addTearDown(repository.dispose);
      addTearDown(callRepository.dispose);

      cubit.startSession(const Duration(minutes: 25));
      cubit.startSession(const Duration(minutes: 5));

      expect(cubit.state.totalDuration, const Duration(minutes: 25));
    });

    test(
      'a non-faceDown reading while waiting updates physicalState but does not arm',
      () async {
        final repository = FakePhysicalStateRepository();
        final callRepository = FakeCallStateRepository();
        final foregroundServiceController = FakeForegroundServiceController();
        final cubit = FocusSessionCubit(
          repository,
          callRepository,
          foregroundServiceController,
          tickInterval: tick,
        );
        addTearDown(cubit.close);
        addTearDown(repository.dispose);
        addTearDown(callRepository.dispose);

        cubit.startSession(const Duration(minutes: 25));
        repository.controller.add(
          const PhysicalStateReading(state: PhysicalState.moving),
        );
        await Future<void>.delayed(Duration.zero);

        expect(cubit.state.status, FocusSessionStatus.waitingForPlacement);
        expect(cubit.state.physicalState.state, PhysicalState.moving);
      },
    );

    test(
      'a sensor failure while waiting surfaces in physicalState without arming',
      () async {
        final repository = FakePhysicalStateRepository();
        final callRepository = FakeCallStateRepository();
        final foregroundServiceController = FakeForegroundServiceController();
        final cubit = FocusSessionCubit(
          repository,
          callRepository,
          foregroundServiceController,
          tickInterval: tick,
        );
        addTearDown(cubit.close);
        addTearDown(repository.dispose);
        addTearDown(callRepository.dispose);

        cubit.startSession(const Duration(minutes: 25));
        repository.controller.add(
          const PhysicalStateReading(
            state: PhysicalState.unknown,
            failure: CapabilityUnavailableFailure('no accelerometer'),
          ),
        );
        await Future<void>.delayed(Duration.zero);

        expect(cubit.state.status, FocusSessionStatus.waitingForPlacement);
        expect(
          cubit.state.physicalState.failure,
          isA<CapabilityUnavailableFailure>(),
        );
      },
    );

    test('a faceDown reading arms and starts the countdown', () {
      fakeAsync((async) {
        final repository = FakePhysicalStateRepository();
        final callRepository = FakeCallStateRepository();
        final foregroundServiceController = FakeForegroundServiceController();
        final cubit = FocusSessionCubit(
          repository,
          callRepository,
          foregroundServiceController,
          tickInterval: tick,
        );
        addTearDown(cubit.close);

        cubit.startSession(const Duration(minutes: 25));
        repository.controller.add(
          const PhysicalStateReading(state: PhysicalState.faceDown),
        );
        async.flushMicrotasks();

        expect(cubit.state.status, FocusSessionStatus.active);
        expect(cubit.state.remaining, const Duration(minutes: 25));

        async.elapse(tick);

        expect(cubit.state.remaining, const Duration(minutes: 25) - tick);
      });
    });

    test(
      'the countdown keeps reflecting live physicalState readings once active',
      () {
        fakeAsync((async) {
          final repository = FakePhysicalStateRepository();
          final callRepository = FakeCallStateRepository();
          final foregroundServiceController = FakeForegroundServiceController();
          final cubit = FocusSessionCubit(
            repository,
            callRepository,
            foregroundServiceController,
            tickInterval: tick,
          );
          addTearDown(cubit.close);

          cubit.startSession(const Duration(minutes: 25));
          repository.controller.add(
            const PhysicalStateReading(state: PhysicalState.faceDown),
          );
          async.flushMicrotasks();

          repository.controller.add(
            const PhysicalStateReading(state: PhysicalState.moving),
          );
          async.flushMicrotasks();

          expect(cubit.state.physicalState.state, PhysicalState.moving);
          expect(cubit.state.status, FocusSessionStatus.active);
        });
      },
    );

    test('reaching zero remaining completes the session and stops ticking', () {
      fakeAsync((async) {
        final repository = FakePhysicalStateRepository();
        final callRepository = FakeCallStateRepository();
        final foregroundServiceController = FakeForegroundServiceController();
        final cubit = FocusSessionCubit(
          repository,
          callRepository,
          foregroundServiceController,
          tickInterval: tick,
        );
        addTearDown(cubit.close);

        cubit.startSession(const Duration(seconds: 3));
        repository.controller.add(
          const PhysicalStateReading(state: PhysicalState.faceDown),
        );
        async.flushMicrotasks();

        async.elapse(const Duration(seconds: 3));

        expect(cubit.state.status, FocusSessionStatus.completed);
        expect(cubit.state.remaining, Duration.zero);

        // Further elapsed time must not change anything — the ticker
        // should have been cancelled, not just ignored.
        final stateAfterCompletion = cubit.state;
        async.elapse(const Duration(seconds: 5));
        expect(cubit.state, stateAfterCompletion);
      });
    });

    test('endSession from waitingForPlacement cancels without ever arming', () {
      final repository = FakePhysicalStateRepository();
      final callRepository = FakeCallStateRepository();
      final foregroundServiceController = FakeForegroundServiceController();
      final cubit = FocusSessionCubit(
        repository,
        callRepository,
        foregroundServiceController,
        tickInterval: tick,
      );
      addTearDown(cubit.close);
      addTearDown(repository.dispose);
      addTearDown(callRepository.dispose);

      cubit.startSession(const Duration(minutes: 25));
      cubit.endSession();

      expect(cubit.state.status, FocusSessionStatus.cancelled);
    });

    test(
      'endSession from active preserves the remaining time reached so far',
      () {
        fakeAsync((async) {
          final repository = FakePhysicalStateRepository();
          final callRepository = FakeCallStateRepository();
          final foregroundServiceController = FakeForegroundServiceController();
          final cubit = FocusSessionCubit(
            repository,
            callRepository,
            foregroundServiceController,
            tickInterval: tick,
          );
          addTearDown(cubit.close);

          cubit.startSession(const Duration(minutes: 1));
          repository.controller.add(
            const PhysicalStateReading(state: PhysicalState.faceDown),
          );
          async.flushMicrotasks();
          async.elapse(const Duration(seconds: 20));

          cubit.endSession();

          expect(cubit.state.status, FocusSessionStatus.cancelled);
          expect(cubit.state.remaining, const Duration(seconds: 40));

          // Ticking must have genuinely stopped.
          final stateAfterCancel = cubit.state;
          async.elapse(const Duration(seconds: 10));
          expect(cubit.state, stateAfterCancel);
        });
      },
    );

    test('pause() stops the countdown and resume() continues it', () {
      fakeAsync((async) {
        final repository = FakePhysicalStateRepository();
        final callRepository = FakeCallStateRepository();
        final foregroundServiceController = FakeForegroundServiceController();
        final cubit = FocusSessionCubit(
          repository,
          callRepository,
          foregroundServiceController,
          tickInterval: tick,
        );
        addTearDown(cubit.close);

        cubit.startSession(const Duration(minutes: 1));
        repository.controller.add(
          const PhysicalStateReading(state: PhysicalState.faceDown),
        );
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 10));

        cubit.pause();
        expect(cubit.state.status, FocusSessionStatus.paused);

        final remainingWhenPaused = cubit.state.remaining;
        async.elapse(const Duration(seconds: 10));
        expect(cubit.state.remaining, remainingWhenPaused);

        cubit.resume();
        expect(cubit.state.status, FocusSessionStatus.active);
        async.elapse(const Duration(seconds: 5));
        expect(
          cubit.state.remaining,
          remainingWhenPaused - const Duration(seconds: 5),
        );
      });
    });

    test('endSession is ignored when idle or already ended', () {
      final repository = FakePhysicalStateRepository();
      final callRepository = FakeCallStateRepository();
      final foregroundServiceController = FakeForegroundServiceController();
      final cubit = FocusSessionCubit(
        repository,
        callRepository,
        foregroundServiceController,
        tickInterval: tick,
      );
      addTearDown(cubit.close);
      addTearDown(repository.dispose);
      addTearDown(callRepository.dispose);

      cubit.endSession();
      expect(cubit.state.status, FocusSessionStatus.idle);
    });

    test(
      'a pickupCandidate reading while active interrupts the session and pauses the timer',
      () {
        fakeAsync((async) {
          final repository = FakePhysicalStateRepository();
          final callRepository = FakeCallStateRepository();
          final foregroundServiceController = FakeForegroundServiceController();
          final cubit = FocusSessionCubit(
            repository,
            callRepository,
            foregroundServiceController,
            tickInterval: tick,
          );
          addTearDown(cubit.close);

          cubit.startSession(const Duration(minutes: 1));
          repository.controller.add(
            const PhysicalStateReading(state: PhysicalState.faceDown),
          );
          async.flushMicrotasks();
          async.elapse(const Duration(seconds: 10));

          repository.controller.add(
            const PhysicalStateReading(state: PhysicalState.pickupCandidate),
          );
          async.flushMicrotasks();

          expect(cubit.state.status, FocusSessionStatus.interrupted);
          expect(cubit.state.violationCount, 1);
          final remainingWhenInterrupted = cubit.state.remaining;

          // The timer must have genuinely stopped, not just be ignored.
          async.elapse(const Duration(seconds: 10));
          expect(cubit.state.remaining, remainingWhenInterrupted);
        });
      },
    );

    test(
      'a faceUp reading while active also interrupts (a fast flip need not pass through pickupCandidate)',
      () {
        fakeAsync((async) {
          final repository = FakePhysicalStateRepository();
          final callRepository = FakeCallStateRepository();
          final foregroundServiceController = FakeForegroundServiceController();
          final cubit = FocusSessionCubit(
            repository,
            callRepository,
            foregroundServiceController,
            tickInterval: tick,
          );
          addTearDown(cubit.close);

          cubit.startSession(const Duration(minutes: 1));
          repository.controller.add(
            const PhysicalStateReading(state: PhysicalState.faceDown),
          );
          async.flushMicrotasks();

          repository.controller.add(
            const PhysicalStateReading(state: PhysicalState.faceUp),
          );
          async.flushMicrotasks();

          expect(cubit.state.status, FocusSessionStatus.interrupted);
          expect(cubit.state.violationCount, 1);
        });
      },
    );

    test(
      'returning face-down after an interruption resumes the countdown from where it left off',
      () {
        fakeAsync((async) {
          final repository = FakePhysicalStateRepository();
          final callRepository = FakeCallStateRepository();
          final foregroundServiceController = FakeForegroundServiceController();
          final cubit = FocusSessionCubit(
            repository,
            callRepository,
            foregroundServiceController,
            tickInterval: tick,
          );
          addTearDown(cubit.close);

          cubit.startSession(const Duration(minutes: 1));
          repository.controller.add(
            const PhysicalStateReading(state: PhysicalState.faceDown),
          );
          async.flushMicrotasks();
          async.elapse(const Duration(seconds: 10));

          repository.controller.add(
            const PhysicalStateReading(state: PhysicalState.pickupCandidate),
          );
          async.flushMicrotasks();
          final remainingWhenInterrupted = cubit.state.remaining;

          repository.controller.add(
            const PhysicalStateReading(state: PhysicalState.faceDown),
          );
          async.flushMicrotasks();

          expect(cubit.state.status, FocusSessionStatus.active);
          expect(cubit.state.remaining, remainingWhenInterrupted);

          async.elapse(const Duration(seconds: 5));
          expect(
            cubit.state.remaining,
            remainingWhenInterrupted - const Duration(seconds: 5),
          );
        });
      },
    );

    test(
      'a second, unrelated violation episode increments the count again',
      () {
        fakeAsync((async) {
          final repository = FakePhysicalStateRepository();
          final callRepository = FakeCallStateRepository();
          final foregroundServiceController = FakeForegroundServiceController();
          final cubit = FocusSessionCubit(
            repository,
            callRepository,
            foregroundServiceController,
            tickInterval: tick,
          );
          addTearDown(cubit.close);

          cubit.startSession(const Duration(minutes: 1));
          repository.controller.add(
            const PhysicalStateReading(state: PhysicalState.faceDown),
          );
          async.flushMicrotasks();

          repository.controller.add(
            const PhysicalStateReading(state: PhysicalState.pickupCandidate),
          );
          async.flushMicrotasks();
          expect(cubit.state.violationCount, 1);

          repository.controller.add(
            const PhysicalStateReading(state: PhysicalState.faceDown),
          );
          async.flushMicrotasks();
          expect(cubit.state.status, FocusSessionStatus.active);

          repository.controller.add(
            const PhysicalStateReading(state: PhysicalState.faceUp),
          );
          async.flushMicrotasks();

          expect(cubit.state.status, FocusSessionStatus.interrupted);
          expect(cubit.state.violationCount, 2);
        });
      },
    );

    test(
      'repeated qualifying readings while already interrupted do not double-count',
      () {
        fakeAsync((async) {
          final repository = FakePhysicalStateRepository();
          final callRepository = FakeCallStateRepository();
          final foregroundServiceController = FakeForegroundServiceController();
          final cubit = FocusSessionCubit(
            repository,
            callRepository,
            foregroundServiceController,
            tickInterval: tick,
          );
          addTearDown(cubit.close);

          cubit.startSession(const Duration(minutes: 1));
          repository.controller.add(
            const PhysicalStateReading(state: PhysicalState.faceDown),
          );
          async.flushMicrotasks();

          repository.controller.add(
            const PhysicalStateReading(state: PhysicalState.pickupCandidate),
          );
          async.flushMicrotasks();
          repository.controller.add(
            const PhysicalStateReading(state: PhysicalState.faceUp),
          );
          async.flushMicrotasks();
          repository.controller.add(
            const PhysicalStateReading(state: PhysicalState.moving),
          );
          async.flushMicrotasks();

          expect(cubit.state.status, FocusSessionStatus.interrupted);
          expect(cubit.state.violationCount, 1);
        });
      },
    );

    test(
      'a violation while not active (e.g. still waiting for placement) is never triggered',
      () {
        final repository = FakePhysicalStateRepository();
        final callRepository = FakeCallStateRepository();
        final foregroundServiceController = FakeForegroundServiceController();
        final cubit = FocusSessionCubit(
          repository,
          callRepository,
          foregroundServiceController,
          tickInterval: tick,
        );
        addTearDown(cubit.close);
        addTearDown(repository.dispose);
        addTearDown(callRepository.dispose);

        cubit.startSession(const Duration(minutes: 1));
        repository.controller.add(
          const PhysicalStateReading(state: PhysicalState.pickupCandidate),
        );

        expect(cubit.state.status, FocusSessionStatus.waitingForPlacement);
        expect(cubit.state.violationCount, 0);
      },
    );

    test(
      'endSession from interrupted ends the session and stops watching for a return',
      () {
        fakeAsync((async) {
          final repository = FakePhysicalStateRepository();
          final callRepository = FakeCallStateRepository();
          final foregroundServiceController = FakeForegroundServiceController();
          final cubit = FocusSessionCubit(
            repository,
            callRepository,
            foregroundServiceController,
            tickInterval: tick,
          );
          addTearDown(cubit.close);

          cubit.startSession(const Duration(minutes: 1));
          repository.controller.add(
            const PhysicalStateReading(state: PhysicalState.faceDown),
          );
          async.flushMicrotasks();
          repository.controller.add(
            const PhysicalStateReading(state: PhysicalState.pickupCandidate),
          );
          async.flushMicrotasks();
          expect(cubit.state.status, FocusSessionStatus.interrupted);

          cubit.endSession();

          expect(cubit.state.status, FocusSessionStatus.cancelled);
          expect(repository.controller.hasListener, isFalse);
        });
      },
    );

    test('close() cancels the physical-state subscription and the ticker', () {
      fakeAsync((async) {
        final repository = FakePhysicalStateRepository();
        final callRepository = FakeCallStateRepository();
        final foregroundServiceController = FakeForegroundServiceController();
        final cubit = FocusSessionCubit(
          repository,
          callRepository,
          foregroundServiceController,
          tickInterval: tick,
        );

        cubit.startSession(const Duration(minutes: 1));
        repository.controller.add(
          const PhysicalStateReading(state: PhysicalState.faceDown),
        );
        async.flushMicrotasks();
        expect(repository.controller.hasListener, isTrue);

        cubit.close();
        async.flushMicrotasks();

        expect(repository.controller.hasListener, isFalse);
        async.elapse(const Duration(seconds: 5)); // must not throw post-close
      });
    });

    group('call exemption', () {
      test(
        'a pickup while a call is ringing does not interrupt the session',
        () {
          fakeAsync((async) {
            final repository = FakePhysicalStateRepository();
            final callRepository = FakeCallStateRepository();
            final foregroundServiceController =
                FakeForegroundServiceController();
            final cubit = FocusSessionCubit(
              repository,
              callRepository,
              foregroundServiceController,
              tickInterval: tick,
            );
            addTearDown(cubit.close);

            cubit.startSession(const Duration(minutes: 1));
            repository.controller.add(
              const PhysicalStateReading(state: PhysicalState.faceDown),
            );
            async.flushMicrotasks();

            callRepository.controller.add(
              const Result.success(CallState.ringing),
            );
            async.flushMicrotasks();
            repository.controller.add(
              const PhysicalStateReading(state: PhysicalState.pickupCandidate),
            );
            async.flushMicrotasks();

            expect(cubit.state.status, FocusSessionStatus.active);
            expect(cubit.state.violationCount, 0);
          });
        },
      );

      test(
        'a pickup while a call is active does not interrupt the session',
        () {
          fakeAsync((async) {
            final repository = FakePhysicalStateRepository();
            final callRepository = FakeCallStateRepository();
            final foregroundServiceController =
                FakeForegroundServiceController();
            final cubit = FocusSessionCubit(
              repository,
              callRepository,
              foregroundServiceController,
              tickInterval: tick,
            );
            addTearDown(cubit.close);

            cubit.startSession(const Duration(minutes: 1));
            repository.controller.add(
              const PhysicalStateReading(state: PhysicalState.faceDown),
            );
            async.flushMicrotasks();

            callRepository.controller.add(
              const Result.success(CallState.active),
            );
            async.flushMicrotasks();
            repository.controller.add(
              const PhysicalStateReading(state: PhysicalState.faceUp),
            );
            async.flushMicrotasks();

            expect(cubit.state.status, FocusSessionStatus.active);
            expect(cubit.state.violationCount, 0);
          });
        },
      );

      test(
        'a pickup right after a call ends is still exempt until the phone is confirmed face-down again',
        () {
          fakeAsync((async) {
            final repository = FakePhysicalStateRepository();
            final callRepository = FakeCallStateRepository();
            final foregroundServiceController =
                FakeForegroundServiceController();
            final cubit = FocusSessionCubit(
              repository,
              callRepository,
              foregroundServiceController,
              tickInterval: tick,
            );
            addTearDown(cubit.close);

            cubit.startSession(const Duration(minutes: 1));
            repository.controller.add(
              const PhysicalStateReading(state: PhysicalState.faceDown),
            );
            async.flushMicrotasks();

            callRepository.controller.add(
              const Result.success(CallState.active),
            );
            async.flushMicrotasks();
            // Still holding the phone, moving, right as the call ends.
            repository.controller.add(
              const PhysicalStateReading(state: PhysicalState.moving),
            );
            async.flushMicrotasks();
            callRepository.controller.add(const Result.success(CallState.none));
            async.flushMicrotasks();
            repository.controller.add(
              const PhysicalStateReading(state: PhysicalState.faceUp),
            );
            async.flushMicrotasks();

            expect(cubit.state.status, FocusSessionStatus.active);
            expect(cubit.state.violationCount, 0);
          });
        },
      );

      test(
        'once the phone is placed face-down after a call ends, a fresh pickup is a real violation',
        () {
          fakeAsync((async) {
            final repository = FakePhysicalStateRepository();
            final callRepository = FakeCallStateRepository();
            final foregroundServiceController =
                FakeForegroundServiceController();
            final cubit = FocusSessionCubit(
              repository,
              callRepository,
              foregroundServiceController,
              tickInterval: tick,
            );
            addTearDown(cubit.close);

            cubit.startSession(const Duration(minutes: 1));
            repository.controller.add(
              const PhysicalStateReading(state: PhysicalState.faceDown),
            );
            async.flushMicrotasks();

            callRepository.controller.add(
              const Result.success(CallState.active),
            );
            async.flushMicrotasks();
            callRepository.controller.add(const Result.success(CallState.none));
            async.flushMicrotasks();

            // Phone genuinely returned to rest after the call.
            repository.controller.add(
              const PhysicalStateReading(state: PhysicalState.faceDown),
            );
            async.flushMicrotasks();

            // A brand new pickup, unrelated to the call, must count normally.
            repository.controller.add(
              const PhysicalStateReading(state: PhysicalState.pickupCandidate),
            );
            async.flushMicrotasks();

            expect(cubit.state.status, FocusSessionStatus.interrupted);
            expect(cubit.state.violationCount, 1);
          });
        },
      );

      test(
        'a call-state repository failure fails open — violations are still detected normally',
        () {
          fakeAsync((async) {
            final repository = FakePhysicalStateRepository();
            final callRepository = FakeCallStateRepository();
            final foregroundServiceController =
                FakeForegroundServiceController();
            final cubit = FocusSessionCubit(
              repository,
              callRepository,
              foregroundServiceController,
              tickInterval: tick,
            );
            addTearDown(cubit.close);

            cubit.startSession(const Duration(minutes: 1));
            repository.controller.add(
              const PhysicalStateReading(state: PhysicalState.faceDown),
            );
            async.flushMicrotasks();

            callRepository.controller.add(
              const Result.failure(PermissionDeniedFailure('denied')),
            );
            async.flushMicrotasks();
            repository.controller.add(
              const PhysicalStateReading(state: PhysicalState.pickupCandidate),
            );
            async.flushMicrotasks();

            expect(cubit.state.status, FocusSessionStatus.interrupted);
            expect(cubit.state.violationCount, 1);
          });
        },
      );
    });

    group('background execution (Phase 8)', () {
      test('startSession starts the foreground service', () {
        final repository = FakePhysicalStateRepository();
        final callRepository = FakeCallStateRepository();
        final foregroundServiceController = FakeForegroundServiceController();
        final cubit = FocusSessionCubit(repository, callRepository, foregroundServiceController, tickInterval: tick);
        addTearDown(cubit.close);
        addTearDown(repository.dispose);
        addTearDown(callRepository.dispose);

        cubit.startSession(const Duration(minutes: 25));

        expect(foregroundServiceController.startCount, 1);
        expect(foregroundServiceController.stopCount, 0);
      });

      test('completing a session stops the foreground service', () {
        fakeAsync((async) {
          final repository = FakePhysicalStateRepository();
          final callRepository = FakeCallStateRepository();
          final foregroundServiceController = FakeForegroundServiceController();
          final cubit = FocusSessionCubit(
            repository,
            callRepository,
            foregroundServiceController,
            tickInterval: tick,
          );
          addTearDown(cubit.close);

          cubit.startSession(const Duration(seconds: 3));
          repository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
          async.flushMicrotasks();
          async.elapse(const Duration(seconds: 3));

          expect(cubit.state.status, FocusSessionStatus.completed);
          expect(foregroundServiceController.startCount, 1);
          expect(foregroundServiceController.stopCount, 1);
        });
      });

      test('ending a session early stops the foreground service', () {
        final repository = FakePhysicalStateRepository();
        final callRepository = FakeCallStateRepository();
        final foregroundServiceController = FakeForegroundServiceController();
        final cubit = FocusSessionCubit(repository, callRepository, foregroundServiceController, tickInterval: tick);
        addTearDown(cubit.close);
        addTearDown(repository.dispose);
        addTearDown(callRepository.dispose);

        cubit.startSession(const Duration(minutes: 25));
        cubit.endSession();

        expect(foregroundServiceController.startCount, 1);
        expect(foregroundServiceController.stopCount, 1);
      });

      test('close() while a session is running also stops the foreground service', () {
        final repository = FakePhysicalStateRepository();
        final callRepository = FakeCallStateRepository();
        final foregroundServiceController = FakeForegroundServiceController();
        final cubit = FocusSessionCubit(repository, callRepository, foregroundServiceController, tickInterval: tick);
        addTearDown(repository.dispose);
        addTearDown(callRepository.dispose);

        cubit.startSession(const Duration(minutes: 25));
        cubit.close();

        expect(foregroundServiceController.stopCount, 1);
      });

      test('starting a fresh session after a previous one ended starts the service again', () {
        final repository = FakePhysicalStateRepository();
        final callRepository = FakeCallStateRepository();
        final foregroundServiceController = FakeForegroundServiceController();
        final cubit = FocusSessionCubit(repository, callRepository, foregroundServiceController, tickInterval: tick);
        addTearDown(cubit.close);
        addTearDown(repository.dispose);
        addTearDown(callRepository.dispose);

        cubit.startSession(const Duration(minutes: 25));
        cubit.endSession();
        cubit.startSession(const Duration(minutes: 10));

        expect(foregroundServiceController.startCount, 2);
        expect(foregroundServiceController.stopCount, 1);
      });

      test('an interruption does not stop the foreground service — monitoring must keep running', () {
        fakeAsync((async) {
          final repository = FakePhysicalStateRepository();
          final callRepository = FakeCallStateRepository();
          final foregroundServiceController = FakeForegroundServiceController();
          final cubit = FocusSessionCubit(
            repository,
            callRepository,
            foregroundServiceController,
            tickInterval: tick,
          );
          addTearDown(cubit.close);

          cubit.startSession(const Duration(minutes: 1));
          repository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
          async.flushMicrotasks();
          repository.controller.add(const PhysicalStateReading(state: PhysicalState.pickupCandidate));
          async.flushMicrotasks();

          expect(cubit.state.status, FocusSessionStatus.interrupted);
          expect(foregroundServiceController.stopCount, 0);
        });
      });
    });
  });
}
