import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Centralized typography — the app has no card surfaces to lean on for
/// hierarchy on most screens, so type scale, weight, and spacing carry
/// that job instead.
///
/// Jost — a modern geometric sans-serif (circular "o", single-story
/// "a"), calm and premium without being a decorative or display face.
///
/// Weights are deliberately restrained to three: Regular (400), Medium
/// (500), Semibold (600) — no 300/700/800. A wider weight ramp doesn't
/// buy more hierarchy than size + weight + opacity + spacing already
/// provide, and it's one of the more common "generated UI" tells when
/// overused.
abstract final class AppTypography {
  /// The full Material [TextTheme], built on Jost.
  static TextTheme textTheme(Color onSurface, Color onSurfaceMuted) {
    final base = GoogleFonts.jostTextTheme();
    return base
        .copyWith(
          displayLarge: base.displayLarge?.copyWith(
            fontWeight: FontWeight.w500,
            letterSpacing: -0.5,
            height: 1.05,
          ),
          headlineSmall: base.headlineSmall?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
          ),
          titleMedium: base.titleMedium?.copyWith(
            fontWeight: FontWeight.w500,
            letterSpacing: -0.1,
          ),
          bodyMedium: base.bodyMedium?.copyWith(
            fontWeight: FontWeight.w400,
            height: 1.4,
          ),
          bodySmall: base.bodySmall?.copyWith(
            fontWeight: FontWeight.w400,
            height: 1.35,
          ),
          labelSmall: base.labelSmall?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        )
        .apply(bodyColor: onSurface, displayColor: onSurface)
        .copyWith(
          bodySmall: base.bodySmall?.copyWith(
            color: onSurfaceMuted,
            fontWeight: FontWeight.w400,
            height: 1.35,
          ),
          labelSmall: base.labelSmall?.copyWith(
            color: onSurfaceMuted,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        );
  }

  /// The countdown display — the single strongest visual element in the
  /// app. Semibold, not thin: large stable numerals carry visual
  /// authority through size and tabular alignment, not through weight
  /// extremes. Tabular figures so the digits don't shift width as they
  /// change every second.
  ///
  /// Doc's type scale (§9.23): "Display XL, 48-64px, Timer/hero number."
  /// This is the *only* thing that gets it — nothing else on any screen
  /// should be sized this close to the actual countdown.
  static TextStyle timer(Color color) {
    return GoogleFonts.jost(
      fontSize: 64,
      fontWeight: FontWeight.w600,
      letterSpacing: -1,
      height: 1,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// "Display, 36-44px, Major numerical information" (doc §9.23) — a
  /// day's total focused time, an all-time stat. Distinct from [timer]
  /// and smaller than `textTheme.displayLarge` (Material's default,
  /// 57px) specifically so these secondary big numbers don't compete
  /// with the one true hero number on a Focus screen.
  static TextStyle heroStat(Color color) {
    return GoogleFonts.jost(
      fontSize: 40,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.5,
      height: 1.05,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}
