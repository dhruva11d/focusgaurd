import 'dart:async';

import 'package:sensors_plus/sensors_plus.dart' as sp;

import '../../../../core/error/app_failure.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/vector3_sample.dart';
import '../../domain/repositories/motion_sensor_repository.dart';
import '../config/motion_sensor_config.dart';

/// [MotionSensorRepository] backed by the `sensors_plus` plugin.
///
/// Two things this wrapper exists to handle that the raw plugin does not:
///
/// 1. **Unavailability without an exception.** On Android, a missing sensor
///    doesn't throw — `SensorManager.registerListener` just never delivers
///    an event. Absence has to be inferred from silence, so each stream
///    races the first real event against [MotionSensorConfig.unavailableTimeout].
/// 2. **A stable [Result]-typed stream per sensor**, independent of the
///    other two — see `Vector3Sample`'s doc comment on why accelerometer,
///    user-accelerometer and gyroscope timestamps are never assumed to be
///    synchronized with each other.
///
/// The raw stream functions are injected (defaulting to the real
/// `sensors_plus` top-level functions) purely so this class is unit
/// testable without a platform channel.
class SensorsPlusMotionSensorRepository implements MotionSensorRepository {
  SensorsPlusMotionSensorRepository({
    Stream<sp.AccelerometerEvent> Function({Duration samplingPeriod})?
    accelerometerEventStream,
    Stream<sp.UserAccelerometerEvent> Function({Duration samplingPeriod})?
    userAccelerometerEventStream,
    Stream<sp.GyroscopeEvent> Function({Duration samplingPeriod})?
    gyroscopeEventStream,
    Duration samplingPeriod = MotionSensorConfig.samplingPeriod,
    Duration unavailableTimeout = MotionSensorConfig.unavailableTimeout,
  }) : _accelerometerEventStream =
           accelerometerEventStream ?? sp.accelerometerEventStream,
       _userAccelerometerEventStream =
           userAccelerometerEventStream ?? sp.userAccelerometerEventStream,
       _gyroscopeEventStream = gyroscopeEventStream ?? sp.gyroscopeEventStream,
       _samplingPeriod = samplingPeriod,
       _unavailableTimeout = unavailableTimeout;

  final Stream<sp.AccelerometerEvent> Function({Duration samplingPeriod})
  _accelerometerEventStream;
  final Stream<sp.UserAccelerometerEvent> Function({Duration samplingPeriod})
  _userAccelerometerEventStream;
  final Stream<sp.GyroscopeEvent> Function({Duration samplingPeriod})
  _gyroscopeEventStream;
  final Duration _samplingPeriod;
  final Duration _unavailableTimeout;

  @override
  late final Stream<Result<AccelerometerSample>> accelerometer =
      _observe<AccelerometerSample>(
        sensorName: 'Accelerometer',
        rawStream: () =>
            _accelerometerEventStream(samplingPeriod: _samplingPeriod).map(
              (e) => AccelerometerSample(
                x: e.x,
                y: e.y,
                z: e.z,
                timestamp: e.timestamp,
              ),
            ),
      );

  @override
  late final Stream<Result<UserAccelerometerSample>> userAccelerometer =
      _observe<UserAccelerometerSample>(
        sensorName: 'User accelerometer',
        rawStream: () =>
            _userAccelerometerEventStream(samplingPeriod: _samplingPeriod).map(
              (e) => UserAccelerometerSample(
                x: e.x,
                y: e.y,
                z: e.z,
                timestamp: e.timestamp,
              ),
            ),
      );

  @override
  late final Stream<Result<GyroscopeSample>> gyroscope =
      _observe<GyroscopeSample>(
        sensorName: 'Gyroscope',
        rawStream: () =>
            _gyroscopeEventStream(samplingPeriod: _samplingPeriod).map(
              (e) => GyroscopeSample(
                x: e.x,
                y: e.y,
                z: e.z,
                timestamp: e.timestamp,
              ),
            ),
      );

  /// Wraps a raw plugin stream into a memoized, [Result]-typed broadcast
  /// stream with unavailability-by-timeout and error mapping.
  ///
  /// The underlying subscription is created lazily on first listener and
  /// torn down when the last listener cancels (standard broadcast
  /// [StreamController] semantics) — no sensor hardware registration stays
  /// alive with nobody observing it.
  Stream<Result<T>> _observe<T>({
    required String sensorName,
    required Stream<T> Function() rawStream,
  }) {
    late final StreamController<Result<T>> controller;
    StreamSubscription<T>? subscription;
    Timer? timeoutTimer;

    controller = StreamController<Result<T>>.broadcast(
      onListen: () {
        var receivedFirstEvent = false;

        timeoutTimer = Timer(_unavailableTimeout, () {
          if (!receivedFirstEvent && !controller.isClosed) {
            controller.add(
              Result.failure(
                CapabilityUnavailableFailure(
                  '$sensorName produced no data within ${_unavailableTimeout.inSeconds}s — '
                  'it may not be present on this device.',
                ),
              ),
            );
          }
        });

        subscription = rawStream().listen(
          (event) {
            receivedFirstEvent = true;
            timeoutTimer?.cancel();
            if (!controller.isClosed) controller.add(Result.success(event));
          },
          onError: (Object error, StackTrace stackTrace) {
            timeoutTimer?.cancel();
            if (!controller.isClosed) {
              controller.add(
                Result.failure(
                  UnexpectedFailure('$sensorName stream error: $error'),
                ),
              );
            }
          },
        );
      },
      onCancel: () {
        timeoutTimer?.cancel();
        subscription?.cancel();
        subscription = null;
      },
    );

    return controller.stream;
  }
}
