import 'package:flutter_test/flutter_test.dart';
import 'package:untitled5/core/error/result.dart';
import 'package:untitled5/features/motion/domain/entities/vector3_sample.dart';
import 'package:untitled5/features/physical_state/data/repositories/motion_backed_physical_state_repository.dart';
import 'package:untitled5/features/physical_state/domain/entities/physical_state.dart';

import '../../../motion/fake_motion_sensor_repository.dart';

void main() {
  group('MotionBackedPhysicalStateRepository', () {
    test('forwards classified readings derived from the underlying motion streams', () async {
      final motionRepository = FakeMotionSensorRepository();
      addTearDown(motionRepository.disposeControllers);
      final repository = MotionBackedPhysicalStateRepository(motionRepository);

      final states = <PhysicalState>[];
      final subscription = repository.physicalState.listen((reading) => states.add(reading.state));
      addTearDown(subscription.cancel);

      final timestamp = DateTime(2026, 1, 1);
      motionRepository.accelerometerController.add(
        Result.success(AccelerometerSample(x: 0, y: 0, z: -9.8, timestamp: timestamp)),
      );
      motionRepository.userAccelerometerController.add(
        Result.success(UserAccelerometerSample(x: 0, y: 0, z: 0, timestamp: timestamp)),
      );
      motionRepository.gyroscopeController.add(
        Result.success(GyroscopeSample(x: 0, y: 0, z: 0, timestamp: timestamp)),
      );
      await Future<void>.delayed(Duration.zero);

      // Not enough time has passed to confirm STABLE yet — still unknown —
      // but this proves the wiring: raw samples in, a classified reading out.
      expect(states, isNotEmpty);
      expect(states.last, PhysicalState.unknown);
    });

    test('subscribing after all listeners cancel gets a fresh detector (no bleed-over)', () async {
      final motionRepository = FakeMotionSensorRepository();
      addTearDown(motionRepository.disposeControllers);
      final repository = MotionBackedPhysicalStateRepository(motionRepository);

      final firstStates = <PhysicalState>[];
      final firstSub = repository.physicalState.listen((reading) => firstStates.add(reading.state));

      // Establish a confirmed faceDown baseline on the first detector instance.
      var t = DateTime(2026, 1, 1);
      for (var i = 0; i < 40; i++) {
        motionRepository.accelerometerController.add(
          Result.success(AccelerometerSample(x: 0, y: 0, z: -9.8, timestamp: t)),
        );
        motionRepository.userAccelerometerController.add(
          Result.success(UserAccelerometerSample(x: 0, y: 0, z: 0, timestamp: t)),
        );
        motionRepository.gyroscopeController.add(
          Result.success(GyroscopeSample(x: 0, y: 0, z: 0, timestamp: t)),
        );
        await Future<void>.delayed(Duration.zero);
        t = t.add(const Duration(milliseconds: 20));
      }
      expect(firstStates.last, PhysicalState.faceDown);

      await firstSub.cancel();
      expect(motionRepository.accelerometerController.hasListener, isFalse);

      final secondStates = <PhysicalState>[];
      final secondSub = repository.physicalState.listen((reading) => secondStates.add(reading.state));
      addTearDown(secondSub.cancel);

      // A single fresh sample: a bled-over detector would still think it's
      // faceDown-and-stable; a fresh one reports unknown until it has
      // enough data again.
      motionRepository.accelerometerController.add(
        Result.success(AccelerometerSample(x: 0, y: 0, z: -9.8, timestamp: t)),
      );
      await Future<void>.delayed(Duration.zero);

      expect(secondStates, [PhysicalState.unknown]);
    });
  });
}
