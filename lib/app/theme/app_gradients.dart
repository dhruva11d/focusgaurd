import 'package:flutter/material.dart';

import 'app_colors.dart';

/// "Accent Glass" — the one vivid gradient the whole app uses for its
/// handful of colored-glass cards (a big tappable choice, a single hero
/// metric): Soft Iris → Lavender Blue, "colored light trapped inside
/// translucent glass." Deliberately a single, consistent combination
/// rather than a different saturated hue per screen — that variety was
/// the earlier version of this pattern, and it read as flashy/unrelated
/// to a focus app rather than as one coherent brand.
///
/// Used sparingly: one or two cards per screen, never a repeated
/// per-item treatment across a list.
abstract final class AppGradients {
  static const List<Color> accent = [
    AppColors.accentLight,
    AppColors.lavenderLight,
  ];

  /// The stat-pill trio from the reference stats screen. These are the one
  /// place the app allows a wider range of hues, and only for small
  /// metric pills — never for buttons, navigation, or state.
  static const List<Color> pillMagenta = [
    Color(0xFFE879E8),
    Color(0xFFE9947F),
    Color(0xFF4A4A3A),
  ];
  static const List<Color> pillIndigo = [
    Color(0xFF2B2E6B),
    Color(0xFF4F5BBE),
    Color(0xFF8EB8D8),
  ];
  static const List<Color> pillSunset = [
    Color(0xFFC8453F),
    Color(0xFFF0803C),
    Color(0xFFF7C35C),
  ];
}
