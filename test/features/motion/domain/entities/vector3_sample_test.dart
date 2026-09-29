import 'package:flutter_test/flutter_test.dart';
import 'package:untitled5/features/motion/domain/entities/vector3_sample.dart';

void main() {
  group('Vector3Sample.magnitude', () {
    test('computes Euclidean magnitude of a 3-4-0-ish vector', () {
      final sample = AccelerometerSample(x: 3, y: 4, z: 0, timestamp: DateTime(2026));

      expect(sample.magnitude, 5.0);
    });

    test('is zero for a zero vector', () {
      final sample = GyroscopeSample(x: 0, y: 0, z: 0, timestamp: DateTime(2026));

      expect(sample.magnitude, 0.0);
    });

    test('ignores sign of individual axes', () {
      final sample = UserAccelerometerSample(x: -1, y: -2, z: -2, timestamp: DateTime(2026));

      expect(sample.magnitude, 3.0);
    });
  });

  group('Vector3Sample equality', () {
    test('two samples with identical fields are equal', () {
      final timestamp = DateTime(2026, 1, 1);

      expect(
        AccelerometerSample(x: 1, y: 2, z: 3, timestamp: timestamp),
        AccelerometerSample(x: 1, y: 2, z: 3, timestamp: timestamp),
      );
    });

    test('samples of different sensor types are never equal even with identical fields', () {
      final timestamp = DateTime(2026, 1, 1);

      expect(
        AccelerometerSample(x: 1, y: 2, z: 3, timestamp: timestamp),
        isNot(equals(UserAccelerometerSample(x: 1, y: 2, z: 3, timestamp: timestamp))),
      );
    });
  });
}
