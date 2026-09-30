import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_palette.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// Builds the light/dark [ThemeData] pair for the app.
///
/// A single source of truth for theming so screens ask for
/// `Theme.of(context)` / `context.palette` rather than importing color
/// tokens directly — that keeps light/dark switching automatic and keeps
/// color decisions out of widget code.
///
/// Light is the primary, fully-realized visual direction (see
/// [AppColors]'s doc comment); the dark theme carries the same
/// [AppPalette] roles onto a near-black base so the Appearance setting's
/// Dark option keeps working, without a from-scratch second design pass.
abstract final class AppTheme {
  static ThemeData light() => _base(AppPalette.light(), Brightness.light);

  static ThemeData dark() => _base(AppPalette.dark(), Brightness.dark);

  static ThemeData _base(AppPalette palette, Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: palette.accent,
      brightness: brightness,
      surface: palette.background,
      onSurface: palette.onSurface,
      primary: palette.accent,
      error: palette.violation,
    );
    final textTheme = AppTypography.textTheme(
      palette.onSurface,
      palette.onSurfaceMuted,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: palette.background,
      textTheme: textTheme,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: palette.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleMedium,
        // Left unset, AppBar estimates status-bar icon brightness from
        // its own `backgroundColor`, which is `Colors.transparent` here
        // — computed as black, so it always picks light (white) icons.
        // That's invisible against this app's light-first background, so
        // it's pinned explicitly to the *theme's* brightness instead (see
        // doc §32, "System bars during dark/light surfaces").
        systemOverlayStyle: brightness == Brightness.light
            ? SystemUiOverlayStyle.dark
            : SystemUiOverlayStyle.light,
      ),
      dividerTheme: DividerThemeData(
        color: palette.hairline,
        thickness: 1,
        space: 1,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: palette.accent,
        selectionHandleColor: palette.accent,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: palette.accent,
        thumbColor: palette.accent,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? palette.accent
              : palette.onSurfaceFaint,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? palette.accent.withValues(alpha: 0.35)
              : palette.hairline,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          side: WidgetStatePropertyAll(BorderSide(color: palette.hairline)),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? palette.accent.withValues(alpha: 0.18)
                : Colors.transparent,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? palette.accent
                : palette.onSurfaceMuted,
          ),
        ),
      ),
      cardTheme: const CardThemeData(elevation: 0, color: Colors.transparent),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.onSurfaceMuted,
          textStyle: textTheme.titleMedium,
        ),
      ),
      iconTheme: IconThemeData(color: palette.onSurfaceMuted),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadii.md)),
        ),
      ),
      extensions: [palette],
    );
  }
}
