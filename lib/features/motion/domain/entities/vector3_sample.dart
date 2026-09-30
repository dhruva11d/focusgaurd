import 'dart:math' as math;

import 'package:equatable/equatable.dart';

/// A single 3-axis reading from a motion sensor.
///
/// [timestamp] comes from the platform's sensor event (Android:
/// uptimeMillis-derived; iOS: CMDeviceMotion), *not* from `DateTime.now()`
/// at the moment the Dart callback ran — the latter would be skewed by
/// isolate/UI-thread scheduling jitter and must never be used for motion
/// math (see Phase 3, which will compute durations from these timestamps).
sealed class Vector3Sample extends Equatable {
  const Vector3Sample({
    required this.x,
    required this.y,
    required this.z,
    required this.timestamp,
  });

  final double x;
  final double y;
  final double z;
  final DateTime timestamp;

  /// Euclidean magnitude of the 3-axis vector.
  ///
  /// A generic transform, not a detection decision — Phase 3 interprets
  /// what a given magnitude *means* (noise vs. movement vs. pickup); this
  /// type only reports the number.
  double get magnitude => math.sqrt(x * x + y * y + z * z);

  @override
  List<Object?> get props => [x, y, z, timestamp];
}

/// Raw accelerometer reading — includes gravity.
final class AccelerometerSample extends Vector3Sample {
  const AccelerometerSample({
    required super.x,
    required super.y,
    required super.z,
    required super.timestamp,
  });
}

/// Accelerometer reading with gravity removed (device-reported estimate).
final class UserAccelerometerSample extends Vector3Sample {
  const UserAccelerometerSample({
    required super.x,
    required super.y,
    required super.z,
    required super.timestamp,
  });
}

/// Raw gyroscope reading — angular velocity in rad/s per axis.
final class GyroscopeSample extends Vector3Sample {
  const GyroscopeSample({
    required super.x,
    required super.y,
    required super.z,
    required super.timestamp,
  });
}
