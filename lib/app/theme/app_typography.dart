import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Centralized typography (spec Part 7) — the app has no card surfaces to
/// lean on for hierarchy, so type scale, weight, and spacing carry that
/// job instead. Manrope was chosen over the far more common Inter for a
/// slightly warmer, less "default redesign" geometric feel while staying
/// just as legible at small sizes.
abstract final class AppTypography {
  /// The full Material [TextTheme], built on Manrope and re-tuned: looser
  /// tracking on headings, tighter on body copy, restrained weights
  /// (nothing above w700) per spec Part 7's "avoid excessive bold text."
  static TextTheme textTheme(Color onSurface, Color onSurfaceMuted) {
    final base = GoogleFonts.manropeTextTheme();
    return base
        .copyWith(
          displayLarge: base.displayLarge?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -1.2,
            height: 1.05,
          ),
          headlineSmall: base.headlineSmall?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: -0.3,
          ),
          titleMedium: base.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: -0.1,
          ),
          bodyMedium: base.bodyMedium?.copyWith(fontWeight: FontWeight.w400, height: 1.4),
          bodySmall: base.bodySmall?.copyWith(fontWeight: FontWeight.w400, height: 1.35),
          labelSmall: base.labelSmall?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: 0.6,
          ),
        )
        .apply(bodyColor: onSurface, displayColor: onSurface)
        .copyWith(
          bodySmall: base.bodySmall?.copyWith(color: onSurfaceMuted, fontWeight: FontWeight.w400, height: 1.35),
          labelSmall: base.labelSmall?.copyWith(
            color: onSurfaceMuted,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.6,
          ),
        );
  }

  /// The countdown display — the single strongest visual element in the
  /// app (spec Part 7: "should be one of the strongest visual elements in
  /// the entire application"). Tabular figures so the digits don't shift
  /// width as they change every second; tight negative tracking for a
  /// precise, technical-but-premium feel rather than a soft rounded one.
  static TextStyle timer(Color color) {
    return GoogleFonts.manrope(
      fontSize: 76,
      fontWeight: FontWeight.w700,
      letterSpacing: -2.5,
      height: 1,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// Small all-caps-style section eyebrow ("YOUR FOCUS", "SESSION
  /// HISTORY") — used instead of card headers to introduce a section.
  static TextStyle eyebrow(Color color) {
    return GoogleFonts.manrope(
      fontSize: 12,
      fontWeight: FontWeight.w700,
      letterSpacing: 2.2,
      color: color,
    );
  }
}
