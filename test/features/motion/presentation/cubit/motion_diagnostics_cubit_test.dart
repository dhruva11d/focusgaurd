import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:untitled5/core/error/app_failure.dart';
import 'package:untitled5/core/error/result.dart';
import 'package:untitled5/features/motion/domain/entities/vector3_sample.dart';
import 'package:untitled5/features/motion/presentation/cubit/motion_diagnostics_cubit.dart';
import 'package:untitled5/features/physical_state/domain/entities/physical_state.dart';
import 'package:untitled5/features/physical_state/domain/entities/physical_state_reading.dart';

import '../../../physical_state/fake_physical_state_repository.dart';
import '../../fake_motion_sensor_repository.dart';

void main() {
  const uiRefreshInterval = Duration(milliseconds: 100);
  final timestamp = DateTime(2026, 1, 1);

  group('MotionDiagnosticsCubit', () {
    test('initial state has no samples, every channel marked stale, and physical state unknown', () {
      final motionRepository = FakeMotionSensorRepository();
      final physicalStateRepository = FakePhysicalStateRepository();
      final cubit = MotionDiagnosticsCubit(
        motionRepository,
        physicalStateRepository,
        uiRefreshInterval: uiRefreshInterval,
      );
      addTearDown(cubit.close);
      addTearDown(motionRepository.disposeControllers);
      addTearDown(physicalStateRepository.dispose);

      expect(cubit.state.accelerometer.isStale, isTrue);
      expect(cubit.state.accelerometer.latestSample, isNull);
      expect(cubit.state.physicalState, const PhysicalStateReading.unknown());
    });

    test('throttles multiple raw samples between ticks down to one flush with the latest value', () {
      fakeAsync((async) {
        final motionRepository = FakeMotionSensorRepository();
        final physicalStateRepository = FakePhysicalStateRepository();
        final cubit = MotionDiagnosticsCubit(
          motionRepository,
          physicalStateRepository,
          uiRefreshInterval: uiRefreshInterval,
        );
        addTearDown(cubit.close);

        motionRepository.accelerometerController.add(
          Result.success(AccelerometerSample(x: 1, y: 0, z: 0, timestamp: timestamp)),
        );
        motionRepository.accelerometerController.add(
          Result.success(AccelerometerSample(x: 2, y: 0, z: 0, timestamp: timestamp)),
        );
        motionRepository.accelerometerController.add(
          Result.success(AccelerometerSample(x: 3, y: 0, z: 0, timestamp: timestamp)),
        );
        async.flushMicrotasks();

        // Nothing flushed to state yet — flush only happens on the UI timer tick.
        expect(cubit.state.accelerometer.latestSample, isNull);

        async.elapse(uiRefreshInterval);

        expect(cubit.state.accelerometer.latestSample?.x, 3);
        expect(cubit.state.accelerometer.isStale, isFalse);
      });
    });

    test('marks a channel stale after enough consecutive silent ticks', () {
      fakeAsync((async) {
        final motionRepository = FakeMotionSensorRepository();
        final physicalStateRepository = FakePhysicalStateRepository();
        final cubit = MotionDiagnosticsCubit(
          motionRepository,
          physicalStateRepository,
          uiRefreshInterval: uiRefreshInterval,
        );
        addTearDown(cubit.close);

        motionRepository.accelerometerController.add(
          Result.success(AccelerometerSample(x: 1, y: 1, z: 1, timestamp: timestamp)),
        );
        async.elapse(uiRefreshInterval);
        expect(cubit.state.accelerometer.isStale, isFalse);

        // 5 more silent ticks (staleAfterMissedTicks) with no new data.
        async.elapse(uiRefreshInterval * 5);

        expect(cubit.state.accelerometer.isStale, isTrue);
        // The last known sample is preserved, not wiped, while stale.
        expect(cubit.state.accelerometer.latestSample?.x, 1);
      });
    });

    test('surfaces a channel failure in state', () {
      fakeAsync((async) {
        final motionRepository = FakeMotionSensorRepository();
        final physicalStateRepository = FakePhysicalStateRepository();
        final cubit = MotionDiagnosticsCubit(
          motionRepository,
          physicalStateRepository,
          uiRefreshInterval: uiRefreshInterval,
        );
        addTearDown(cubit.close);

        motionRepository.gyroscopeController.add(
          const Result.failure(CapabilityUnavailableFailure('no gyroscope on this device')),
        );
        async.elapse(uiRefreshInterval);

        expect(cubit.state.gyroscope.failure, isA<CapabilityUnavailableFailure>());
      });
    });

    test('surfaces the detector\'s physical state reading in state', () {
      fakeAsync((async) {
        final motionRepository = FakeMotionSensorRepository();
        final physicalStateRepository = FakePhysicalStateRepository();
        final cubit = MotionDiagnosticsCubit(
          motionRepository,
          physicalStateRepository,
          uiRefreshInterval: uiRefreshInterval,
        );
        addTearDown(cubit.close);

        physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
        async.elapse(uiRefreshInterval);

        expect(cubit.state.physicalState.state, PhysicalState.faceDown);
      });
    });

    test('close() stops the UI timer and cancels sensor and physical-state subscriptions', () {
      fakeAsync((async) {
        final motionRepository = FakeMotionSensorRepository();
        final physicalStateRepository = FakePhysicalStateRepository();
        final cubit = MotionDiagnosticsCubit(
          motionRepository,
          physicalStateRepository,
          uiRefreshInterval: uiRefreshInterval,
        );

        cubit.close();
        async.flushMicrotasks();

        expect(motionRepository.accelerometerController.hasListener, isFalse);
        expect(motionRepository.userAccelerometerController.hasListener, isFalse);
        expect(motionRepository.gyroscopeController.hasListener, isFalse);
        expect(physicalStateRepository.controller.hasListener, isFalse);

        // A tick that would have fired the UI timer must not touch the closed cubit.
        async.elapse(uiRefreshInterval * 2);
      });
    });
  });
}
