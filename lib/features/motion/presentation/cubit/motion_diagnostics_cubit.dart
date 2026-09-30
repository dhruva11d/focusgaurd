import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/result.dart';
import '../../../physical_state/domain/entities/physical_state_reading.dart';
import '../../../physical_state/domain/repositories/physical_state_repository.dart';
import '../../data/config/motion_sensor_config.dart';
import '../../domain/entities/vector3_sample.dart';
import '../../domain/repositories/motion_sensor_repository.dart';
import 'motion_diagnostics_state.dart';

/// Drives the developer sensor-diagnostics screen (spec §27).
///
/// This Cubit is a **display throttle**, not a detection engine: it buffers
/// the latest [Result]/[PhysicalStateReading] per channel and flushes a
/// consolidated state on a fixed timer
/// ([MotionSensorConfig.diagnosticsUiRefreshInterval]), so the UI rebuilds
/// at a human-readable rate instead of on every ~20ms raw sample.
/// Detection logic itself lives entirely in [PhysicalStateRepository] /
/// `PhysicalStateDetector` — this class only displays what they produce.
///
/// Screen-scoped by design: created when the diagnostics page opens,
/// closed when it's popped. This is *not* the lifecycle pattern real focus
/// monitoring will use (that must survive backgrounding — Phase 8); it's
/// appropriate here only because this is a debug tool the user opens
/// on demand.
class MotionDiagnosticsCubit extends Cubit<MotionDiagnosticsState> {
  MotionDiagnosticsCubit(
    this._motionRepository,
    this._physicalStateRepository, {
    Duration? uiRefreshInterval,
  }) : _uiRefreshInterval =
           uiRefreshInterval ?? MotionSensorConfig.diagnosticsUiRefreshInterval,
       super(const MotionDiagnosticsState()) {
    _start();
  }

  final MotionSensorRepository _motionRepository;
  final PhysicalStateRepository _physicalStateRepository;
  final Duration _uiRefreshInterval;

  final _accelBuffer = _ChannelBuffer<AccelerometerSample>();
  final _userAccelBuffer = _ChannelBuffer<UserAccelerometerSample>();
  final _gyroBuffer = _ChannelBuffer<GyroscopeSample>();
  PhysicalStateReading? _pendingPhysicalState;

  StreamSubscription<Result<AccelerometerSample>>? _accelSub;
  StreamSubscription<Result<UserAccelerometerSample>>? _userAccelSub;
  StreamSubscription<Result<GyroscopeSample>>? _gyroSub;
  StreamSubscription<PhysicalStateReading>? _physicalStateSub;
  Timer? _uiTimer;

  void _start() {
    _accelSub = _motionRepository.accelerometer.listen(
      (result) => _accelBuffer.pending = result,
    );
    _userAccelSub = _motionRepository.userAccelerometer.listen(
      (result) => _userAccelBuffer.pending = result,
    );
    _gyroSub = _motionRepository.gyroscope.listen(
      (result) => _gyroBuffer.pending = result,
    );
    _physicalStateSub = _physicalStateRepository.physicalState.listen(
      (reading) => _pendingPhysicalState = reading,
    );
    _uiTimer = Timer.periodic(_uiRefreshInterval, (_) => _flush());
  }

  void _flush() {
    if (isClosed) return;
    final physicalState = _pendingPhysicalState;
    _pendingPhysicalState = null;
    emit(
      state.copyWith(
        accelerometer: _drain(_accelBuffer, state.accelerometer),
        userAccelerometer: _drain(_userAccelBuffer, state.userAccelerometer),
        gyroscope: _drain(_gyroBuffer, state.gyroscope),
        physicalState: physicalState ?? state.physicalState,
      ),
    );
  }

  SensorChannelDiagnostics<T> _drain<T extends Vector3Sample>(
    _ChannelBuffer<T> buffer,
    SensorChannelDiagnostics<T> previous,
  ) {
    final pending = buffer.pending;
    buffer.pending = null;

    if (pending != null) {
      buffer.ticksSinceUpdate = 0;
      return pending.fold(
        (sample) =>
            SensorChannelDiagnostics<T>(latestSample: sample, isStale: false),
        (failure) => previous.copyWith(failure: failure, isStale: false),
      );
    }

    buffer.ticksSinceUpdate++;
    final isStale =
        buffer.ticksSinceUpdate >= MotionSensorConfig.staleAfterMissedTicks;
    return previous.copyWith(isStale: isStale);
  }

  @override
  Future<void> close() {
    _uiTimer?.cancel();
    _accelSub?.cancel();
    _userAccelSub?.cancel();
    _gyroSub?.cancel();
    _physicalStateSub?.cancel();
    return super.close();
  }
}

/// Mutable sample-and-hold slot for one sensor channel between UI ticks.
class _ChannelBuffer<T extends Vector3Sample> {
  Result<T>? pending;
  int ticksSinceUpdate = 0;
}
