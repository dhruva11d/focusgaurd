import 'package:flutter/animation.dart';

/// Centralized motion vocabulary (spec Part 8/20) — every animation in the
/// app picks a duration/curve from here rather than inventing one, so
/// motion reads as one consistent system instead of per-screen choices.
abstract final class AppMotion {
  /// Interaction feedback — button press, control toggles. Fast enough to
  /// feel instantaneous.
  static const Duration fast = Duration(milliseconds: 140);
  static const Curve fastCurve = Curves.easeOut;

  /// State/screen transitions — the Focus session's view-group changes,
  /// route-level fades.
  static const Duration medium = Duration(milliseconds: 380);
  static const Curve mediumCurve = Curves.easeInOutCubic;

  /// Expressive state motion — phone-visualization reacting to a physical
  /// state change (stabilizing, violation, call).
  static const Duration expressive = Duration(milliseconds: 600);
  static const Curve expressiveCurve = Curves.easeOutCubic;

  /// Ambient background drift — deliberately slow enough that the user
  /// should barely consciously notice it moving at all.
  static const Duration ambient = Duration(seconds: 16);
  static const Curve ambientCurve = Curves.easeInOutSine;

  /// The same drift, further slowed for screens the doc calls a
  /// "dedicated focus environment" (the running/violation focus states):
  /// "Focus mode should reduce motion... the background should become
  /// visually quieter." Still alive, just within the doc's "extremely
  /// subtle: 20-60s+" band rather than its faster "very slow" one.
  static const Duration ambientCalm = Duration(seconds: 48);
}
