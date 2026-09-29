import 'dart:async';

import 'package:untitled5/core/error/result.dart';
import 'package:untitled5/features/motion/domain/entities/vector3_sample.dart';
import 'package:untitled5/features/motion/domain/repositories/motion_sensor_repository.dart';

/// Test double for [MotionSensorRepository] with controllable streams,
/// shared by every test that needs to push scripted sensor events without
/// a real device.
class FakeMotionSensorRepository implements MotionSensorRepository {
  final accelerometerController = StreamController<Result<AccelerometerSample>>.broadcast();
  final userAccelerometerController = StreamController<Result<UserAccelerometerSample>>.broadcast();
  final gyroscopeController = StreamController<Result<GyroscopeSample>>.broadcast();

  @override
  Stream<Result<AccelerometerSample>> get accelerometer => accelerometerController.stream;

  @override
  Stream<Result<UserAccelerometerSample>> get userAccelerometer => userAccelerometerController.stream;

  @override
  Stream<Result<GyroscopeSample>> get gyroscope => gyroscopeController.stream;

  Future<void> disposeControllers() async {
    await accelerometerController.close();
    await userAccelerometerController.close();
    await gyroscopeController.close();
  }
}
