import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:untitled5/core/error/app_failure.dart';
import 'package:untitled5/core/error/result.dart';
import 'package:untitled5/features/motion/data/repositories/sensors_plus_motion_sensor_repository.dart';
import 'package:untitled5/features/motion/domain/entities/vector3_sample.dart';

void main() {
  group('SensorsPlusMotionSensorRepository.accelerometer', () {
    test('maps a raw AccelerometerEvent into a successful domain sample', () async {
      final rawController = StreamController<AccelerometerEvent>();
      addTearDown(rawController.close);

      final repository = SensorsPlusMotionSensorRepository(
        accelerometerEventStream: ({samplingPeriod = Duration.zero}) => rawController.stream,
      );

      final results = <Result<AccelerometerSample>>[];
      final subscription = repository.accelerometer.listen(results.add);
      addTearDown(subscription.cancel);

      final timestamp = DateTime(2026, 1, 1);
      rawController.add(AccelerometerEvent(1, 2, 3, timestamp));
      await Future<void>.delayed(Duration.zero);

      expect(results, [
        Result<AccelerometerSample>.success(
          AccelerometerSample(x: 1, y: 2, z: 3, timestamp: timestamp),
        ),
      ]);
    });

    test('maps a raw stream error into an UnexpectedFailure', () async {
      final rawController = StreamController<AccelerometerEvent>();
      addTearDown(rawController.close);

      final repository = SensorsPlusMotionSensorRepository(
        accelerometerEventStream: ({samplingPeriod = Duration.zero}) => rawController.stream,
      );

      final results = <Result<AccelerometerSample>>[];
      final subscription = repository.accelerometer.listen(results.add);
      addTearDown(subscription.cancel);

      rawController.addError('native channel exploded');
      await Future<void>.delayed(Duration.zero);

      expect(results, hasLength(1));
      expect(results.single.isFailure, isTrue);
      expect(
        results.single.fold((_) => null, (failure) => failure),
        isA<UnexpectedFailure>(),
      );
    });

    test('reports CapabilityUnavailableFailure when no event arrives before the timeout', () {
      fakeAsync((async) {
        final rawController = StreamController<AccelerometerEvent>();
        addTearDown(rawController.close);

        final repository = SensorsPlusMotionSensorRepository(
          accelerometerEventStream: ({samplingPeriod = Duration.zero}) => rawController.stream,
          unavailableTimeout: const Duration(seconds: 2),
        );

        final results = <Result<AccelerometerSample>>[];
        final subscription = repository.accelerometer.listen(results.add);
        addTearDown(subscription.cancel);

        async.elapse(const Duration(seconds: 2));

        expect(results, hasLength(1));
        expect(
          results.single.fold((_) => null, (failure) => failure),
          isA<CapabilityUnavailableFailure>(),
        );
      });
    });

    test('a late event after the timeout still comes through as success', () {
      fakeAsync((async) {
        final rawController = StreamController<AccelerometerEvent>();
        addTearDown(rawController.close);

        final repository = SensorsPlusMotionSensorRepository(
          accelerometerEventStream: ({samplingPeriod = Duration.zero}) => rawController.stream,
          unavailableTimeout: const Duration(seconds: 2),
        );

        final results = <Result<AccelerometerSample>>[];
        final subscription = repository.accelerometer.listen(results.add);
        addTearDown(subscription.cancel);

        async.elapse(const Duration(seconds: 2));
        final timestamp = DateTime(2026, 1, 1);
        rawController.add(AccelerometerEvent(1, 1, 1, timestamp));
        async.flushMicrotasks();

        expect(results, hasLength(2));
        expect(results.first.isFailure, isTrue);
        expect(
          results.last,
          Result<AccelerometerSample>.success(AccelerometerSample(x: 1, y: 1, z: 1, timestamp: timestamp)),
        );
      });
    });

    test('cancels the underlying subscription when the last listener cancels', () async {
      final rawController = StreamController<AccelerometerEvent>();
      addTearDown(rawController.close);

      final repository = SensorsPlusMotionSensorRepository(
        accelerometerEventStream: ({samplingPeriod = Duration.zero}) => rawController.stream,
      );

      final subscription = repository.accelerometer.listen((_) {});
      expect(rawController.hasListener, isTrue);

      await subscription.cancel();
      expect(rawController.hasListener, isFalse);
    });
  });
}
