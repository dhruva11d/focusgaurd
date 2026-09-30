import 'dart:ui';

import 'package:flutter/material.dart';

import '../app/theme/app_palette.dart';
import '../app/theme/app_spacing.dart';
import 'grain_overlay.dart';

/// The one dark, smoky-navy glass card per screen — the focus timer, the
/// shared community session surface. This is the main contrast element
/// in the "light environment, dark primary card" hierarchy: everything
/// else on screen is light/neutral, and this is the single object that
/// carries visual weight.
///
/// Not a flat fill — a subtle vertical gradient (`heroSurfaceStart` to
/// `heroSurfaceEnd`) gives it the "smoky navy" depth the reference
/// material describes, plus the same soft ambient shadow and top-edge
/// highlight every other glass surface gets, just tuned darker.
///
/// Text placed inside a [HeroCard] should use `palette.heroOnSurface`/
/// `heroOnSurfaceMuted`, not the normal `onSurface`/`onSurfaceMuted`
/// roles — those are tuned for light surfaces and would be
/// low-contrast on this dark one.
class HeroCard extends StatelessWidget {
  const HeroCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.xl),
    this.borderRadius = const BorderRadius.all(Radius.circular(AppRadii.xl)),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: palette.glassShadow.withValues(alpha: 0.22),
            blurRadius: 40,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: borderRadius,
              border: Border.all(color: palette.heroBorder, width: 1),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [palette.heroSurfaceStart, palette.heroSurfaceEnd],
              ),
            ),
            child: Stack(
              children: [
                const GrainOverlay(opacity: 0.09),
                Padding(padding: padding, child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
