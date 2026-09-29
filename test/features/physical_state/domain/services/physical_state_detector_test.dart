import 'package:flutter_test/flutter_test.dart';
import 'package:untitled5/core/error/app_failure.dart';
import 'package:untitled5/core/error/result.dart';
import 'package:untitled5/features/motion/domain/entities/vector3_sample.dart';
import 'package:untitled5/features/physical_state/domain/entities/physical_state.dart';
import 'package:untitled5/features/physical_state/domain/services/physical_state_detector.dart';

/// Every test in this file drives [PhysicalStateDetector] with a scripted,
/// timestamped sequence of samples and asserts the exact resulting state —
/// no timers, no real or faked wall-clock waiting, per spec §32's
/// "deterministic prerecorded sensor sequences".
void main() {
  final t0 = DateTime(2026, 1, 1, 12, 0, 0);

  /// Feeds [count] calm, resting samples spaced [step] apart starting at
  /// [start], oriented per [gz] (accelerometer z), to whichever detector.
  /// Returns the timestamp of the last sample fed.
  DateTime feedResting(
    PhysicalStateDetector detector, {
    required DateTime start,
    required int count,
    required double gz,
    double gx = 0,
    double gy = 0,
    Duration step = const Duration(milliseconds: 20),
  }) {
    var t = start;
    for (var i = 0; i < count; i++) {
      detector.onAccelerometer(Result.success(AccelerometerSample(x: gx, y: gy, z: gz, timestamp: t)));
      detector.onUserAccelerometer(
        Result.success(UserAccelerometerSample(x: 0, y: 0, z: 0, timestamp: t)),
      );
      detector.onGyroscope(Result.success(GyroscopeSample(x: 0, y: 0, z: 0, timestamp: t)));
      t = t.add(step);
    }
    return t;
  }

  /// Feeds [count] vigorously moving samples (large user-accel and gyro
  /// magnitude) spaced [step] apart. Accelerometer keeps reporting the same
  /// [gz]-biased vector so the gravity estimate isn't the thing under test
  /// here — only the motion/rotation magnitude is.
  DateTime feedMoving(
    PhysicalStateDetector detector, {
    required DateTime start,
    required int count,
    double gz = 0,
    Duration step = const Duration(milliseconds: 20),
  }) {
    var t = start;
    for (var i = 0; i < count; i++) {
      detector.onAccelerometer(Result.success(AccelerometerSample(x: 0, y: 0, z: gz, timestamp: t)));
      detector.onUserAccelerometer(
        Result.success(UserAccelerometerSample(x: 4, y: 0, z: 0, timestamp: t)),
      );
      detector.onGyroscope(Result.success(GyroscopeSample(x: 3, y: 0, z: 0, timestamp: t)));
      t = t.add(step);
    }
    return t;
  }

  group('cold start', () {
    test('reports unknown before any samples arrive', () {
      final detector = PhysicalStateDetector();
      expect(detector.currentState, PhysicalState.unknown);
    });

    test('reports unknown until all three channels have reported at least once', () {
      final detector = PhysicalStateDetector();
      detector.onAccelerometer(Result.success(AccelerometerSample(x: 0, y: 0, z: -9.8, timestamp: t0)));
      expect(detector.currentState, PhysicalState.unknown);
      detector.onUserAccelerometer(
        Result.success(UserAccelerometerSample(x: 0, y: 0, z: 0, timestamp: t0)),
      );
      expect(detector.currentState, PhysicalState.unknown);
    });
  });

  group('stabilization and orientation', () {
    test('settles into faceDown after sustained calm with gravity pointing screen-down', () {
      final detector = PhysicalStateDetector();
      feedResting(detector, start: t0, count: 40, gz: -9.8); // 40 * 20ms = 800ms > 500ms threshold

      expect(detector.currentState, PhysicalState.faceDown);
    });

    test('settles into faceUp after sustained calm with gravity pointing screen-up', () {
      final detector = PhysicalStateDetector();
      feedResting(detector, start: t0, count: 40, gz: 9.8);

      expect(detector.currentState, PhysicalState.faceUp);
    });

    test('settles into generic stable when calm but orientation is ambiguous (on edge)', () {
      final detector = PhysicalStateDetector();
      // Standing on its edge: gravity reads almost entirely on x, not z.
      feedResting(detector, start: t0, count: 40, gx: 9.8, gz: 0);

      expect(detector.currentState, PhysicalState.stable);
    });

    test('does not confirm faceDown before the stabilization duration has elapsed', () {
      final detector = PhysicalStateDetector();
      // Only 200ms of calm — below the 500ms stabilization threshold.
      feedResting(detector, start: t0, count: 10, gz: -9.8);

      expect(detector.currentState, isNot(PhysicalState.faceDown));
    });
  });

  group('false-positive protection', () {
    test('a single noisy sample does not flip a resting device to moving', () {
      final detector = PhysicalStateDetector();
      final afterRest = feedResting(detector, start: t0, count: 40, gz: -9.8);
      expect(detector.currentState, PhysicalState.faceDown);

      // One noisy sample, then immediately back to calm.
      detector.onUserAccelerometer(
        Result.success(UserAccelerometerSample(x: 5, y: 0, z: 0, timestamp: afterRest)),
      );
      detector.onGyroscope(
        Result.success(GyroscopeSample(x: 4, y: 0, z: 0, timestamp: afterRest)),
      );
      feedResting(
        detector,
        start: afterRest.add(const Duration(milliseconds: 20)),
        count: 3,
        gz: -9.8,
      );

      expect(detector.currentState, PhysicalState.faceDown);
    });

    test('brief motion that resolves before motionConfirmDuration never reports moving', () {
      final detector = PhysicalStateDetector();
      final afterRest = feedResting(detector, start: t0, count: 40, gz: -9.8);

      // 40ms of motion — under the 80ms motionConfirmDuration.
      feedMoving(detector, start: afterRest, count: 2, gz: -9.8);

      expect(detector.currentState, PhysicalState.faceDown);
    });

    test('desk vibration (motion without prior faceDown rest) reports moving, never pickupCandidate', () {
      final detector = PhysicalStateDetector();
      // ambiguous rest (on edge), not faceDown
      final afterRest = feedResting(detector, start: t0, count: 40, gx: 9.8, gz: 0);
      expect(detector.currentState, PhysicalState.stable);

      feedMoving(detector, start: afterRest, count: 30); // 600ms of sustained motion

      expect(detector.currentState, PhysicalState.moving);
    });
  });

  group('pickup detection', () {
    test('sustained motion following a faceDown rest is upgraded to pickupCandidate', () {
      final detector = PhysicalStateDetector();
      final afterRest = feedResting(detector, start: t0, count: 40, gz: -9.8);
      expect(detector.currentState, PhysicalState.faceDown);

      // 80ms to confirm moving, then more to cross the 300ms pickup-evidence duration.
      feedMoving(detector, start: afterRest, count: 20); // 400ms total

      expect(detector.currentState, PhysicalState.pickupCandidate);
    });

    test('pickupCandidate resolves to faceUp once the device settles screen-up', () {
      final detector = PhysicalStateDetector();
      final afterRest = feedResting(detector, start: t0, count: 40, gz: -9.8);
      final afterMotion = feedMoving(detector, start: afterRest, count: 20);
      expect(detector.currentState, PhysicalState.pickupCandidate);

      feedResting(detector, start: afterMotion, count: 40, gz: 9.8);

      expect(detector.currentState, PhysicalState.faceUp);
    });

    test('a fast flip can settle directly into faceUp without lingering in pickupCandidate', () {
      final detector = PhysicalStateDetector();
      final afterRest = feedResting(detector, start: t0, count: 40, gz: -9.8);

      // Only 100ms of motion — enough to confirm "moving" (>80ms) but under
      // the 300ms pickup-evidence duration — then straight to a faceUp rest.
      final afterMotion = feedMoving(detector, start: afterRest, count: 5);
      expect(detector.currentState, PhysicalState.moving);

      feedResting(detector, start: afterMotion, count: 40, gz: 9.8);

      expect(detector.currentState, PhysicalState.faceUp);
    });

    test('placedDown is emitted exactly once when returning to faceDown, then settles to faceDown', () {
      final detector = PhysicalStateDetector();
      final afterRest = feedResting(detector, start: t0, count: 40, gz: -9.8);
      final afterMotion = feedMoving(detector, start: afterRest, count: 20);
      expect(detector.currentState, PhysicalState.pickupCandidate);

      // Feed calm samples one at a time, recording *every* onX call's
      // result (not just one per tick) — each is an independent emission
      // on the real physicalState stream (each channel is a separate
      // subscription in MotionBackedPhysicalStateRepository), and the
      // one-shot placedDown reading can land on any of the three calls
      // within the tick that first confirms stability, not necessarily
      // the last.
      var t = afterMotion;
      final states = <PhysicalState>[];
      for (var i = 0; i < 40; i++) {
        states.add(
          detector.onAccelerometer(Result.success(AccelerometerSample(x: 0, y: 0, z: -9.8, timestamp: t))).state,
        );
        states.add(
          detector
              .onUserAccelerometer(Result.success(UserAccelerometerSample(x: 0, y: 0, z: 0, timestamp: t)))
              .state,
        );
        states.add(
          detector.onGyroscope(Result.success(GyroscopeSample(x: 0, y: 0, z: 0, timestamp: t))).state,
        );
        t = t.add(const Duration(milliseconds: 20));
      }

      expect(states, contains(PhysicalState.placedDown));
      expect(states.where((s) => s == PhysicalState.placedDown), hasLength(1));
      expect(states.last, PhysicalState.faceDown);
      // placedDown must be immediately followed by faceDown, not appear again later.
      final placedDownIndex = states.indexOf(PhysicalState.placedDown);
      expect(states[placedDownIndex + 1], PhysicalState.faceDown);
    });

    test('settling back to faceDown when it was NOT faceDown before motion is plain faceDown, not placedDown', () {
      final detector = PhysicalStateDetector();
      // Starts faceUp, gets moved, settles back down face-down: this is a
      // first-time placement, not a "returned to rest" event.
      final afterRest = feedResting(detector, start: t0, count: 40, gz: 9.8);
      expect(detector.currentState, PhysicalState.faceUp);
      final afterMotion = feedMoving(detector, start: afterRest, count: 20);

      feedResting(detector, start: afterMotion, count: 40, gz: -9.8);

      expect(detector.currentState, PhysicalState.faceDown);
    });
  });

  group('sensor failure handling', () {
    test('any channel failure forces state to unknown with that failure attached', () {
      final detector = PhysicalStateDetector();
      feedResting(detector, start: t0, count: 40, gz: -9.8);
      expect(detector.currentState, PhysicalState.faceDown);

      const failure = CapabilityUnavailableFailure('gyroscope unavailable');
      final reading = detector.onGyroscope(const Result.failure(failure));

      expect(reading.state, PhysicalState.unknown);
      expect(reading.failure, failure);
      expect(detector.currentState, PhysicalState.unknown);
    });

    test('detection resumes normally once a failed channel recovers', () {
      final detector = PhysicalStateDetector();
      feedResting(detector, start: t0, count: 40, gz: -9.8);
      detector.onGyroscope(const Result.failure(CapabilityUnavailableFailure('flaky')));
      expect(detector.currentState, PhysicalState.unknown);

      final recoveredStart = t0.add(const Duration(seconds: 5));
      feedResting(detector, start: recoveredStart, count: 40, gz: -9.8);

      expect(detector.currentState, PhysicalState.faceDown);
    });
  });
}
