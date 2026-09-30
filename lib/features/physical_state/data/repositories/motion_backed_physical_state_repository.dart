import 'dart:async';

import '../../../motion/domain/repositories/motion_sensor_repository.dart';
import '../../domain/entities/physical_state_reading.dart';
import '../../domain/repositories/physical_state_repository.dart';
import '../../domain/services/physical_state_detector.dart';

/// [PhysicalStateRepository] driven by a live [MotionSensorRepository].
///
/// A fresh [PhysicalStateDetector] is created each time listeners go from
/// zero to one (same broadcast-controller lifecycle pattern as
/// `SensorsPlusMotionSensorRepository`): whoever starts observing gets a
/// clean detection history rather than inheriting stale state from a
/// previous, unrelated observation window.
class MotionBackedPhysicalStateRepository implements PhysicalStateRepository {
  MotionBackedPhysicalStateRepository(this._motionSensorRepository);

  final MotionSensorRepository _motionSensorRepository;

  @override
  late final Stream<PhysicalStateReading> physicalState = _observe();

  Stream<PhysicalStateReading> _observe() {
    late final StreamController<PhysicalStateReading> controller;
    StreamSubscription<Object?>? accelSub;
    StreamSubscription<Object?>? userAccelSub;
    StreamSubscription<Object?>? gyroSub;

    controller = StreamController<PhysicalStateReading>.broadcast(
      onListen: () {
        final detector = PhysicalStateDetector();

        accelSub = _motionSensorRepository.accelerometer.listen((result) {
          if (!controller.isClosed)
            controller.add(detector.onAccelerometer(result));
        });
        userAccelSub = _motionSensorRepository.userAccelerometer.listen((
          result,
        ) {
          if (!controller.isClosed)
            controller.add(detector.onUserAccelerometer(result));
        });
        gyroSub = _motionSensorRepository.gyroscope.listen((result) {
          if (!controller.isClosed)
            controller.add(detector.onGyroscope(result));
        });
      },
      onCancel: () {
        accelSub?.cancel();
        userAccelSub?.cancel();
        gyroSub?.cancel();
        accelSub = null;
        userAccelSub = null;
        gyroSub = null;
      },
    );

    return controller.stream;
  }
}
