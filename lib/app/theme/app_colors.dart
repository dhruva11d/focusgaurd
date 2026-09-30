import 'package:flutter/material.dart';

/// Centralized color tokens so screens never hardcode raw [Color] values.
///
/// "Pearl Iris" — the app's color identity: a pearl-mist neutral canvas,
/// a single soft-iris brand accent (never a second competing hue for
/// interaction), a restrained lavender/misty-sky pair for atmosphere and
/// occasional secondary emphasis, and muted coral held back for rare,
/// gentle/warm moments rather than any state color. Deliberately not a
/// single aggressive brand color and not a rainbow of equally-loud
/// accents — the personality comes from the *relationship* between a few
/// closely related cool hues plus one warm one, not from saturation.
///
/// Light is the primary, fully-realized "Liquid Glass" environment; dark
/// carries the same roles onto a near-black base for the Appearance
/// setting's Dark option. [AppTheme] picks between them per [Brightness];
/// screens only ever read [AppPalette] off the theme.
abstract final class AppColors {
  // Light environment — the primary visual direction.
  static const Color backgroundLight = Color(0xFFF4F5F8); // Pearl Mist
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceRaisedLight = Color(0xFFE9EDF5); // Cloud Blue
  static const Color onBackgroundLight = Color(0xFF202434); // Deep Ink
  static const Color onBackgroundMutedLight = Color(0xFF687084); // Slate Mist
  static const Color onBackgroundFaintLight = Color(0xFFA4AAB8); // Silver Slate
  static const Color hairlineLight = Color(0x1A202434);
  static const Color glowBlueLight = Color(0xFF8EB8D8); // Misty Sky
  static const Color glowVioletLight = Color(0xFF9A91DE); // Lavender Blue

  // Dark environment — same roles, for the Appearance setting's Dark
  // option; not where design effort is concentrated. Values are the
  // light-mode hues brightened for contrast against a dark base, not a
  // separate palette.
  static const Color backgroundDark = Color(0xFF12141D);
  static const Color surfaceDark = Color(0xFF181B26);
  static const Color surfaceRaisedDark = Color(0xFF20283A); // Midnight Ink
  static const Color onBackgroundDark = Color(0xFFF4F5F8); // Pearl Mist
  static const Color onBackgroundMutedDark = Color(0xFFA9AFC0);
  static const Color onBackgroundFaintDark = Color(0xFF6E7488);
  static const Color hairlineDark = Color(0x1FFFFFFF);
  static const Color glowBlueDark = Color(0xFF8B95E0);
  static const Color glowVioletDark = Color(0xFFB0A6F0);

  // The "hero card" — a dark, ink-blue glass surface used for the one
  // primary object per screen (the focus timer, the shared session
  // surface), floating on the light background as the main contrast
  // element. In dark mode there's no separate contrast to create (the
  // whole environment is already dark), so it collapses onto the normal
  // raised-surface/text roles there — [AppColors.surfaceRaisedDark]
  // already *is* Midnight Ink.
  static const Color heroSurfaceLight = Color(0xFF20283A); // Midnight Ink
  static const Color heroSurfaceLightGradientEnd = Color(
    0xFF35415A,
  ); // Slate Blue
  static const Color heroOnSurfaceLight = Color(0xFFF4F5F8); // Pearl Mist
  static const Color heroOnSurfaceMutedLight = Color(
    0xFFA4AAB8,
  ); // Silver Slate

  // Accent — the single brand color, used selectively for interactive
  // elements (never a second decorative hue alongside it).
  static const Color accentDark = Color(0xFF8B95E8);
  static const Color accentLight = Color(0xFF6875D8); // Soft Iris

  // Secondary/atmospheric accents — environmental tint and occasional
  // secondary emphasis, never the primary interactive color.
  static const Color lavenderLight = Color(0xFF9A91DE); // Lavender Blue
  static const Color lavenderDark = Color(0xFFB0A6F0);
  static const Color mistySkyLight = Color(0xFF8EB8D8);
  static const Color mistySkyDark = Color(0xFFA0C6E2);

  // The warm human element — extremely controlled use only (gentle
  // destructive actions, warm notifications, never a semantic state).
  static const Color mutedCoralLight = Color(0xFFD98F8D);
  static const Color mutedCoralDark = Color(0xFFE3A19F);

  // Semantic state colors — muted, never saturated/neon, and kept
  // independent from the brand palette so state communication never
  // gets confused with decoration.
  static const Color secureDark = Color(0xFF4FC79B);
  static const Color secureLight = Color(0xFF38A982);
  static const Color pendingDark = Color(0xFFDBA85C);
  static const Color pendingLight = Color(0xFFC18A3A);
  static const Color violationDark = Color(0xFFE87A80);
  static const Color violationLight = Color(0xFFD45B61);
  static const Color offlineDark = Color(0xFF9AA0B0);
  static const Color offlineLight = Color(0xFF7C8494);
}
