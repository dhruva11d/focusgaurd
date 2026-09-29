import 'package:flutter/material.dart';

import 'app_colors.dart';

/// The product's semantic + glass-material tokens, as a [ThemeExtension] —
/// this is what screens actually read (`context.palette`), never
/// [AppColors] directly, so light/dark and any future retuning stays in
/// one place.
///
/// [ColorScheme] alone isn't enough vocabulary here: FocusGuard's states
/// (secure/pending/violation) and its glass material (fill/border/
/// highlight/blur) aren't roles Material's scheme has slots for.
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.surfaceRaised,
    required this.onSurface,
    required this.onSurfaceMuted,
    required this.onSurfaceFaint,
    required this.hairline,
    required this.glowBlue,
    required this.glowViolet,
    required this.accent,
    required this.secure,
    required this.pending,
    required this.violation,
    required this.glassFill,
    required this.glassBorder,
    required this.glassHighlight,
    required this.glassBlurSigma,
  });

  factory AppPalette.dark() => AppPalette(
    background: AppColors.backgroundDark,
    surface: AppColors.surfaceDark,
    surfaceRaised: AppColors.surfaceRaisedDark,
    onSurface: AppColors.onBackgroundDark,
    onSurfaceMuted: AppColors.onBackgroundMutedDark,
    onSurfaceFaint: AppColors.onBackgroundFaintDark,
    hairline: AppColors.hairlineDark,
    glowBlue: AppColors.glowBlueDark,
    glowViolet: AppColors.glowVioletDark,
    accent: AppColors.accentDark,
    secure: AppColors.secureDark,
    pending: AppColors.pendingDark,
    violation: AppColors.violationDark,
    glassFill: Colors.white.withValues(alpha: 0.06),
    glassBorder: Colors.white.withValues(alpha: 0.14),
    glassHighlight: Colors.white.withValues(alpha: 0.10),
    glassBlurSigma: 28,
  );

  factory AppPalette.light() => AppPalette(
    background: AppColors.backgroundLight,
    surface: AppColors.surfaceLight,
    surfaceRaised: AppColors.surfaceRaisedLight,
    onSurface: AppColors.onBackgroundLight,
    onSurfaceMuted: AppColors.onBackgroundMutedLight,
    onSurfaceFaint: AppColors.onBackgroundFaintLight,
    hairline: AppColors.hairlineLight,
    glowBlue: AppColors.glowBlueLight,
    glowViolet: AppColors.glowVioletLight,
    accent: AppColors.accentLight,
    secure: AppColors.secureLight,
    pending: AppColors.pendingLight,
    violation: AppColors.violationLight,
    glassFill: Colors.white.withValues(alpha: 0.55),
    glassBorder: Colors.black.withValues(alpha: 0.08),
    glassHighlight: Colors.white.withValues(alpha: 0.65),
    glassBlurSigma: 22,
  );

  final Color background;
  final Color surface;
  final Color surfaceRaised;
  final Color onSurface;
  final Color onSurfaceMuted;
  final Color onSurfaceFaint;
  final Color hairline;
  final Color glowBlue;
  final Color glowViolet;
  final Color accent;
  final Color secure;
  final Color pending;
  final Color violation;
  final Color glassFill;
  final Color glassBorder;
  final Color glassHighlight;
  final double glassBlurSigma;

  @override
  AppPalette copyWith({
    Color? background,
    Color? surface,
    Color? surfaceRaised,
    Color? onSurface,
    Color? onSurfaceMuted,
    Color? onSurfaceFaint,
    Color? hairline,
    Color? glowBlue,
    Color? glowViolet,
    Color? accent,
    Color? secure,
    Color? pending,
    Color? violation,
    Color? glassFill,
    Color? glassBorder,
    Color? glassHighlight,
    double? glassBlurSigma,
  }) {
    return AppPalette(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      onSurface: onSurface ?? this.onSurface,
      onSurfaceMuted: onSurfaceMuted ?? this.onSurfaceMuted,
      onSurfaceFaint: onSurfaceFaint ?? this.onSurfaceFaint,
      hairline: hairline ?? this.hairline,
      glowBlue: glowBlue ?? this.glowBlue,
      glowViolet: glowViolet ?? this.glowViolet,
      accent: accent ?? this.accent,
      secure: secure ?? this.secure,
      pending: pending ?? this.pending,
      violation: violation ?? this.violation,
      glassFill: glassFill ?? this.glassFill,
      glassBorder: glassBorder ?? this.glassBorder,
      glassHighlight: glassHighlight ?? this.glassHighlight,
      glassBlurSigma: glassBlurSigma ?? this.glassBlurSigma,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceRaised: Color.lerp(surfaceRaised, other.surfaceRaised, t)!,
      onSurface: Color.lerp(onSurface, other.onSurface, t)!,
      onSurfaceMuted: Color.lerp(onSurfaceMuted, other.onSurfaceMuted, t)!,
      onSurfaceFaint: Color.lerp(onSurfaceFaint, other.onSurfaceFaint, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      glowBlue: Color.lerp(glowBlue, other.glowBlue, t)!,
      glowViolet: Color.lerp(glowViolet, other.glowViolet, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      secure: Color.lerp(secure, other.secure, t)!,
      pending: Color.lerp(pending, other.pending, t)!,
      violation: Color.lerp(violation, other.violation, t)!,
      glassFill: Color.lerp(glassFill, other.glassFill, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      glassHighlight: Color.lerp(glassHighlight, other.glassHighlight, t)!,
      glassBlurSigma: (glassBlurSigma + (other.glassBlurSigma - glassBlurSigma) * t),
    );
  }
}

/// `context.palette` — the one way screens should reach FocusGuard's
/// design tokens.
extension AppPaletteContext on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
}
