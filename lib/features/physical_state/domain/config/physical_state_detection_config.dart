/// Centralized, explainable thresholds for [PhysicalStateDetector].
///
/// Every value here is a starting estimate, not a proven constant — spec §9
/// is explicit that thresholds must be validated through physical-device
/// testing before being trusted. Keeping them in one place (rather than
/// scattered through the detector) is what makes that validation tractable:
/// tune here, not by hunting through algorithm code.
abstract final class PhysicalStateDetectionConfig {
  /// User-accelerometer magnitude (m/s², gravity already removed by the
  /// platform) below which a sample counts as "calm" rather than linear
  /// movement.
  static const double motionMagnitudeThreshold = 0.6;

  /// Gyroscope magnitude (rad/s) below which a sample counts as
  /// rotation-free.
  static const double rotationThreshold = 0.5;

  /// How long "calm" must persist — measured from sensor-provided
  /// timestamps, never wall-clock (spec §28) — before the device is
  /// confirmed STABLE.
  static const Duration stabilizationDuration = Duration(milliseconds: 500);

  /// How long "not calm" must persist before MOVING is confirmed.
  ///
  /// Deliberately much shorter than [stabilizationDuration]: settling into
  /// rest should be conservative (a device that's actually still shouldn't
  /// be falsely reported STABLE from a brief lull), but leaving rest should
  /// be responsive (a real pickup's opening moment shouldn't be missed
  /// waiting out a long confirmation window).
  static const Duration motionConfirmDuration = Duration(milliseconds: 80);

  /// How long sustained motion evidence must accrue — while the device was
  /// resting face-down immediately beforehand — before MOVING is upgraded
  /// to PICKUP_CANDIDATE. The primary defense against a single jostle or
  /// desk vibration reading as a pickup (spec §12): one instant of motion
  /// is never enough on its own.
  static const Duration pickupEvidenceDuration = Duration(milliseconds: 300);

  /// Smoothing factor for the low-pass filter that isolates gravity from
  /// the raw accelerometer signal — the technique Android's own sensor
  /// docs describe for separating gravity from linear acceleration.
  /// Closer to 1 means slower to react and more resistant to linear
  /// acceleration corrupting the orientation estimate.
  static const double gravityFilterAlpha = 0.85;

  /// Minimum |normalized z| of the estimated gravity vector required to
  /// confidently call an orientation face-up or face-down. Below this, the
  /// device is treated as "ambiguous" (on its side, propped up, mid-turn)
  /// rather than guessing.
  static const double orientationConfidenceThreshold = 0.75;
}
