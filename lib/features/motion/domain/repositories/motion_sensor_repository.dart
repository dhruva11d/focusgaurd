import '../../../../core/error/result.dart';
import '../entities/vector3_sample.dart';

/// Domain-facing access to the device's motion sensors.
///
/// Deliberately platform-agnostic: nothing above this interface knows that
/// `sensors_plus` (or any other plugin) exists. Each stream reports
/// [Result] rather than throwing, because "sensor unavailable" is an
/// expected, handleable outcome (§31), not an exceptional one.
///
/// Streams are broadcast and long-lived for the app's lifetime — callers
/// subscribe and cancel their own subscriptions; they do not own the
/// underlying sensor hardware registration.
abstract class MotionSensorRepository {
  Stream<Result<AccelerometerSample>> get accelerometer;
  Stream<Result<UserAccelerometerSample>> get userAccelerometer;
  Stream<Result<GyroscopeSample>> get gyroscope;
}
