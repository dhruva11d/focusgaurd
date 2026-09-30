import 'package:sensors_plus/sensors_plus.dart';

/// Centralized, explainable configuration for raw motion-sensor observation.
///
/// This is infrastructure config (how we talk to the sensors), not
/// detection config (what a "pickup" or "face-down" looks like) — that
/// belongs to Phase 3's physical-state detector and will live in its own
/// centralized place, kept separate from this one.
abstract final class MotionSensorConfig {
  /// Native sampling period requested from the platform sensor.
  ///
  /// [SensorInterval.gameInterval] (~20ms / ~50Hz) is chosen because Phase 3
  /// detection needs enough resolution to distinguish a brief tap/vibration
  /// from a sustained pickup motion; [SensorInterval.normalInterval]
  /// (~200ms / 5Hz) is too coarse for that. Must be validated against real
  /// device battery/CPU behavior once detection logic exists.
  static const Duration samplingPeriod = SensorInterval.gameInterval;

  /// How long to wait for a sensor's first event after subscribing before
  /// treating it as unavailable on this device.
  ///
  /// sensors_plus does not throw when a sensor is absent on Android — the
  /// platform silently returns no events — so absence has to be inferred
  /// from silence, not from a thrown exception.
  static const Duration unavailableTimeout = Duration(seconds: 2);

  /// How often the diagnostics UI redraws.
  ///
  /// Deliberately decoupled from [samplingPeriod]: raw samples arrive at
  /// ~50Hz, but rebuilding a widget tree that often is wasted work for a
  /// human-readable debug display. Intermediate samples are dropped
  /// (sample-and-hold), not queued.
  static const Duration diagnosticsUiRefreshInterval = Duration(
    milliseconds: 100,
  );

  /// Consecutive missed UI-refresh ticks after which a channel is shown as
  /// stale in diagnostics (~500ms of silence at the default refresh rate).
  static const int staleAfterMissedTicks = 5;
}
