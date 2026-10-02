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
  /// A modest, standard step up from Material 3's own default type scale
  /// (displayLarge 57, bodyLarge 16, titleMedium 16, bodyMedium 14,
  /// bodySmall 12, labelSmall 11) — every role gets larger, in the same
  /// relative order, rather than one role jumping ahead of its neighbors.
  /// Kept deliberately modest (roughly +1 to +2px per role) since several
  /// screens are already laid out close to their width/overflow budget.
  static const double _displayLargeSize = 58;
  static const double _headlineSmallSize = 26;
  static const double _titleMediumSize = 18;
  static const double _bodyLargeSize = 17;
  static const double _bodyMediumSize = 15;
  static const double _bodySmallSize = 13;
  static const double _labelSmallSize = 12;

  /// The full Material [TextTheme], built on Jost.
  static TextTheme textTheme(Color onSurface, Color onSurfaceMuted) {
    final base = GoogleFonts.jostTextTheme();
    return base
        .copyWith(
          displayLarge: base.displayLarge?.copyWith(
            fontSize: _displayLargeSize,
            fontWeight: FontWeight.w500,
            letterSpacing: -0.5,
            height: 1.05,
          ),
          headlineSmall: base.headlineSmall?.copyWith(
            fontSize: _headlineSmallSize,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
          ),
          titleMedium: base.titleMedium?.copyWith(
            fontSize: _titleMediumSize,
            fontWeight: FontWeight.w500,
            letterSpacing: -0.1,
          ),
          bodyLarge: base.bodyLarge?.copyWith(fontSize: _bodyLargeSize),
          bodyMedium: base.bodyMedium?.copyWith(
            fontSize: _bodyMediumSize,
            fontWeight: FontWeight.w400,
            height: 1.4,
          ),
          bodySmall: base.bodySmall?.copyWith(
            fontSize: _bodySmallSize,
            fontWeight: FontWeight.w400,
            height: 1.35,
          ),
          labelSmall: base.labelSmall?.copyWith(
            fontSize: _labelSmallSize,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        )
        .apply(bodyColor: onSurface, displayColor: onSurface)
        .copyWith(
          bodySmall: base.bodySmall?.copyWith(
            fontSize: _bodySmallSize,
            color: onSurfaceMuted,
            fontWeight: FontWeight.w400,
            height: 1.35,
          ),
          labelSmall: base.labelSmall?.copyWith(
            fontSize: _labelSmallSize,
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
      fontSize: 44,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.5,
      height: 1.05,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// The app's own name ("FocusGuard"), wherever it appears as a title —
  /// currently Home's and Mode Selection's `AppBar`s. Deliberately its own
  /// style rather than the shared `titleMedium` every other screen's
  /// `AppBar` title uses (that would make "Settings," "Get Ready," and
  /// every other screen title just as large) — larger, semibold, and
  /// slightly tightened, so the wordmark itself reads as a considered
  /// piece of brand type rather than a plain screen heading.
  static TextStyle appName(Color color) {
    return GoogleFonts.jost(
      fontSize: 24,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.4,
      color: color,
    );
  }
}
