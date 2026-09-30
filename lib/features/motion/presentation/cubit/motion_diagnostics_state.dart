import 'package:equatable/equatable.dart';

import '../../../../core/error/app_failure.dart';
import '../../../physical_state/domain/entities/physical_state_reading.dart';
import '../../domain/entities/vector3_sample.dart';

/// Diagnostics view of a single sensor channel: last known sample (if any),
/// last known failure (if any), and whether we've heard from it recently.
class SensorChannelDiagnostics<T extends Vector3Sample> extends Equatable {
  const SensorChannelDiagnostics({
    this.latestSample,
    this.failure,
    this.isStale = true,
  });

  final T? latestSample;
  final AppFailure? failure;

  /// True until the first sample/failure arrives, and again after
  /// [MotionSensorConfig.staleAfterMissedTicks] consecutive UI-refresh
  /// ticks with no new data — signals "this display may not reflect the
  /// sensor's current state" without claiming the sensor definitely failed.
  final bool isStale;

  SensorChannelDiagnostics<T> copyWith({
    T? latestSample,
    AppFailure? failure,
    bool? isStale,
  }) {
    return SensorChannelDiagnostics<T>(
      latestSample: latestSample ?? this.latestSample,
      failure: failure ?? this.failure,
      isStale: isStale ?? this.isStale,
    );
  }

  @override
  List<Object?> get props => [latestSample, failure, isStale];
}

/// UI-throttled snapshot of all three motion sensor channels.
///
/// This state updates at [MotionSensorConfig.diagnosticsUiRefreshInterval],
/// not at the sensors' native sampling rate — it exists purely so a human
/// can read the numbers on screen. Phase 3's physical-state detector must
/// not consume this state as its data source; it subscribes to
/// [MotionSensorRepository] directly at full rate.
class MotionDiagnosticsState extends Equatable {
  const MotionDiagnosticsState({
    this.accelerometer = const SensorChannelDiagnostics(),
    this.userAccelerometer = const SensorChannelDiagnostics(),
    this.gyroscope = const SensorChannelDiagnostics(),
    this.physicalState = const PhysicalStateReading.unknown(),
  });

  final SensorChannelDiagnostics<AccelerometerSample> accelerometer;
  final SensorChannelDiagnostics<UserAccelerometerSample> userAccelerometer;
  final SensorChannelDiagnostics<GyroscopeSample> gyroscope;

  /// The detector's live classification (spec §27: diagnostics must show
  /// "current physical state" alongside the raw values it was derived
  /// from). Sample-and-hold at the same UI refresh cadence as the raw
  /// channels — see [MotionDiagnosticsCubit].
  final PhysicalStateReading physicalState;

  MotionDiagnosticsState copyWith({
    SensorChannelDiagnostics<AccelerometerSample>? accelerometer,
    SensorChannelDiagnostics<UserAccelerometerSample>? userAccelerometer,
    SensorChannelDiagnostics<GyroscopeSample>? gyroscope,
    PhysicalStateReading? physicalState,
  }) {
    return MotionDiagnosticsState(
      accelerometer: accelerometer ?? this.accelerometer,
      userAccelerometer: userAccelerometer ?? this.userAccelerometer,
      gyroscope: gyroscope ?? this.gyroscope,
      physicalState: physicalState ?? this.physicalState,
    );
  }

  @override
  List<Object?> get props => [
    accelerometer,
    userAccelerometer,
    gyroscope,
    physicalState,
  ];
}
