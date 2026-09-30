import 'dart:math' as math;

import '../../../../core/error/app_failure.dart';
import '../../../../core/error/result.dart';
import '../../../motion/domain/entities/vector3_sample.dart';
import '../config/physical_state_detection_config.dart';
import '../entities/physical_state.dart';
import '../entities/physical_state_reading.dart';

/// Instantaneous orientation read from the smoothed gravity estimate.
/// Private to this file — Phase 4+ only ever sees [PhysicalState].
enum _Orientation { faceUp, faceDown, ambiguous }

/// Turns raw motion samples into a [PhysicalState], one sample at a time.
///
/// **Pure and synchronous.** This class does no I/O, starts no timers, and
/// never touches `DateTime.now()` — every duration it reasons about comes
/// from the timestamp carried on the triggering sample (spec §28). That
/// makes it fully deterministic: feed it a scripted sequence of samples
/// with crafted timestamps and the output is exactly reproducible, which is
/// what spec §32's "deterministic prerecorded sensor sequences" testing
/// asks for. Anything timer-based (throttling a UI, retrying a
/// subscription) belongs in the layer that wraps this class, not in it.
///
/// **Synchronization strategy** (spec §28 requires stating one explicitly):
/// accelerometer, user-accelerometer and gyroscope arrive as three
/// independent streams. This detector keeps the latest known sample from
/// each and re-evaluates on every new sample from any of the three,
/// against whatever the other two most recently reported — a "last-known-
/// value join". At ~50Hz per channel that bounds cross-channel staleness to
/// roughly one sampling period (~20ms), which is more than adequate for the
/// coarse, temporally-smoothed classification this detector makes; it is
/// not adequate for anything requiring precise instant-by-instant fusion.
///
/// **Design note for Phase 5**: [PhysicalState.pickupCandidate] is an
/// early signal, not a required gate. A fast flip from face-down can settle
/// directly into [PhysicalState.faceUp] without ever reporting
/// pickupCandidate in between, if it re-stabilizes before
/// [PhysicalStateDetectionConfig.pickupEvidenceDuration] elapses. Phase 5
/// must key violation logic off the settled orientation (or sustained
/// motion), not off having observed pickupCandidate specifically.
class PhysicalStateDetector {
  PhysicalStateReading _reading = const PhysicalStateReading.unknown();

  AccelerometerSample? _latestAccel;
  UserAccelerometerSample? _latestUserAccel;
  GyroscopeSample? _latestGyro;

  AppFailure? _accelFailure;
  AppFailure? _userAccelFailure;
  AppFailure? _gyroFailure;

  bool _gravityInitialized = false;
  double _gx = 0, _gy = 0, _gz = 0;

  DateTime? _calmSince;
  DateTime? _notCalmSince;

  /// What the device was resting as immediately before the motion episode
  /// currently in progress started — `null` if not currently moving.
  PhysicalState? _restingOrientationBeforeMotion;

  PhysicalStateReading get currentReading => _reading;
  PhysicalState get currentState => _reading.state;

  PhysicalStateReading onAccelerometer(Result<AccelerometerSample> result) {
    return result.fold(
      (sample) {
        _accelFailure = null;
        _latestAccel = sample;
        _updateGravityEstimate(sample);
        return _recompute(sample.timestamp);
      },
      (failure) {
        _accelFailure = failure;
        return _recomputeUnavailable(failure);
      },
    );
  }

  PhysicalStateReading onUserAccelerometer(
    Result<UserAccelerometerSample> result,
  ) {
    return result.fold(
      (sample) {
        _userAccelFailure = null;
        _latestUserAccel = sample;
        return _recompute(sample.timestamp);
      },
      (failure) {
        _userAccelFailure = failure;
        return _recomputeUnavailable(failure);
      },
    );
  }

  PhysicalStateReading onGyroscope(Result<GyroscopeSample> result) {
    return result.fold(
      (sample) {
        _gyroFailure = null;
        _latestGyro = sample;
        return _recompute(sample.timestamp);
      },
      (failure) {
        _gyroFailure = failure;
        return _recomputeUnavailable(failure);
      },
    );
  }

  void _updateGravityEstimate(AccelerometerSample sample) {
    if (!_gravityInitialized) {
      _gx = sample.x;
      _gy = sample.y;
      _gz = sample.z;
      _gravityInitialized = true;
      return;
    }
    const alpha = PhysicalStateDetectionConfig.gravityFilterAlpha;
    _gx = alpha * _gx + (1 - alpha) * sample.x;
    _gy = alpha * _gy + (1 - alpha) * sample.y;
    _gz = alpha * _gz + (1 - alpha) * sample.z;
  }

  PhysicalStateReading _recomputeUnavailable(AppFailure failure) {
    // A failed channel makes the whole reading untrustworthy — never keep
    // reporting a stale confident state once we've lost a data source
    // (spec §31). Clear temporal bookkeeping so recovery starts clean
    // rather than resuming duration math against a stale timestamp.
    _calmSince = null;
    _notCalmSince = null;
    _restingOrientationBeforeMotion = null;
    return _setReading(
      PhysicalStateReading(state: PhysicalState.unknown, failure: failure),
    );
  }

  PhysicalStateReading _recompute(DateTime now) {
    final firstFailure = _accelFailure ?? _userAccelFailure ?? _gyroFailure;
    if (firstFailure != null) return _recomputeUnavailable(firstFailure);

    final accel = _latestAccel;
    final userAccel = _latestUserAccel;
    final gyro = _latestGyro;
    if (accel == null || userAccel == null || gyro == null) {
      return _setReading(const PhysicalStateReading.unknown());
    }

    final isCalm =
        userAccel.magnitude <
            PhysicalStateDetectionConfig.motionMagnitudeThreshold &&
        gyro.magnitude < PhysicalStateDetectionConfig.rotationThreshold;

    if (isCalm) {
      _notCalmSince = null;
      _calmSince ??= now;
    } else {
      _calmSince = null;
      _notCalmSince ??= now;
    }

    final stableConfirmed =
        _calmSince != null &&
        now.difference(_calmSince!) >=
            PhysicalStateDetectionConfig.stabilizationDuration;
    final motionConfirmed =
        _notCalmSince != null &&
        now.difference(_notCalmSince!) >=
            PhysicalStateDetectionConfig.motionConfirmDuration;

    final orientation = _classifyOrientation();
    final next = _transition(
      stableConfirmed: stableConfirmed,
      motionConfirmed: motionConfirmed,
      orientation: orientation,
      now: now,
    );
    return _setReading(PhysicalStateReading(state: next));
  }

  PhysicalState _transition({
    required bool stableConfirmed,
    required bool motionConfirmed,
    required _Orientation orientation,
    required DateTime now,
  }) {
    final current = _reading.state;
    final atRestGroup = switch (current) {
      PhysicalState.unknown ||
      PhysicalState.stable ||
      PhysicalState.faceDown ||
      PhysicalState.faceUp ||
      PhysicalState.placedDown => true,
      PhysicalState.moving || PhysicalState.pickupCandidate => false,
    };

    if (atRestGroup) {
      if (motionConfirmed) {
        _restingOrientationBeforeMotion = current == PhysicalState.unknown
            ? null
            : current;
        return PhysicalState.moving;
      }
      if (stableConfirmed) {
        return switch (orientation) {
          _Orientation.faceDown => PhysicalState.faceDown,
          _Orientation.faceUp => PhysicalState.faceUp,
          _Orientation.ambiguous => PhysicalState.stable,
        };
      }
      // Mid-debounce: neither confirmed yet. Hold the last classification
      // rather than flapping the public state on every sample.
      return current;
    }

    // Currently moving or pickupCandidate.
    if (stableConfirmed) {
      final wasFaceDown =
          _restingOrientationBeforeMotion == PhysicalState.faceDown;
      _restingOrientationBeforeMotion = null;
      return switch (orientation) {
        _Orientation.faceDown when wasFaceDown => PhysicalState.placedDown,
        _Orientation.faceDown => PhysicalState.faceDown,
        _Orientation.faceUp => PhysicalState.faceUp,
        _Orientation.ambiguous => PhysicalState.stable,
      };
    }

    // Evidence must be *continuous*, not merely "some time has passed since
    // motion first began": `_notCalmSince` resets to null the instant a
    // calm sample arrives, so if the device goes quiet again before
    // crossing pickupEvidenceDuration — even briefly, even before
    // stableConfirmed has had time to fire — this correctly stops accruing
    // rather than promoting to pickupCandidate off stale elapsed time.
    if (current == PhysicalState.moving &&
        _restingOrientationBeforeMotion == PhysicalState.faceDown &&
        _notCalmSince != null &&
        now.difference(_notCalmSince!) >=
            PhysicalStateDetectionConfig.pickupEvidenceDuration) {
      return PhysicalState.pickupCandidate;
    }

    return current;
  }

  _Orientation _classifyOrientation() {
    final norm = math.sqrt(_gx * _gx + _gy * _gy + _gz * _gz);
    if (norm < 1e-6) return _Orientation.ambiguous;
    final nz = _gz / norm;
    const threshold =
        PhysicalStateDetectionConfig.orientationConfidenceThreshold;
    if (nz <= -threshold) return _Orientation.faceDown;
    if (nz >= threshold) return _Orientation.faceUp;
    return _Orientation.ambiguous;
  }

  PhysicalStateReading _setReading(PhysicalStateReading reading) {
    _reading = reading;
    return reading;
  }
}
