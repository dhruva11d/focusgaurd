import 'package:flutter/material.dart';

/// Centralized color tokens so screens never hardcode raw [Color] values.
///
/// The palette is built for a dark-first "Liquid Glass" environment (spec:
/// near-black/charcoal/navy base, restrained blue-violet accent, muted
/// semantic colors for state) with a light counterpart that carries the
/// same roles — [AppTheme] is what actually picks between them per
/// [Brightness], screens only ever read [AppPalette] off the theme.
abstract final class AppColors {
  // Dark environment — the primary visual direction.
  static const Color backgroundDark = Color(0xFF0A0B10);
  static const Color surfaceDark = Color(0xFF14161D);
  static const Color surfaceRaisedDark = Color(0xFF1B1E27);
  static const Color onBackgroundDark = Color(0xFFF2F3F7);
  static const Color onBackgroundMutedDark = Color(0xFFA3A7B7);
  static const Color onBackgroundFaintDark = Color(0xFF666B7D);
  static const Color hairlineDark = Color(0x1FFFFFFF);
  static const Color glowBlueDark = Color(0xFF4C6FFF);
  static const Color glowVioletDark = Color(0xFF8B5CF6);

  // Light environment — same roles, lifted onto a soft near-white base.
  static const Color backgroundLight = Color(0xFFF4F5F9);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceRaisedLight = Color(0xFFFFFFFF);
  static const Color onBackgroundLight = Color(0xFF15171F);
  static const Color onBackgroundMutedLight = Color(0xFF60636F);
  static const Color onBackgroundFaintLight = Color(0xFF9498A6);
  static const Color hairlineLight = Color(0x1A15171F);
  static const Color glowBlueLight = Color(0xFF5B7CFF);
  static const Color glowVioletLight = Color(0xFF9B6BF0);

  // Accent — the same restrained blue-violet in both environments, tuned
  // per-brightness for contrast rather than switching hue.
  static const Color accentDark = Color(0xFF7C8BFF);
  static const Color accentLight = Color(0xFF4C5CE0);

  // Semantic state colors — muted, never saturated/neon (spec Part 6/8).
  static const Color secureDark = Color(0xFF4ADE9C);
  static const Color secureLight = Color(0xFF19A874);
  static const Color pendingDark = Color(0xFFE8B15C);
  static const Color pendingLight = Color(0xFFB9791E);
  static const Color violationDark = Color(0xFFFF6B6F);
  static const Color violationLight = Color(0xFFD8383E);
}
