import 'dart:ui';

import 'package:flutter/material.dart';

import '../app/theme/app_palette.dart';
import '../app/theme/app_spacing.dart';

/// A single piece of "Liquid Glass" — a soft ambient shadow, blurred
/// backdrop, low-opacity fill with a top-edge highlight (light catching
/// the material's upper edge), and a hairline border. This is the *only*
/// place glass's visual recipe is defined; every glass control in the
/// app builds on this rather than reimplementing blur/opacity/shadow per
/// widget.
///
/// The shadow sits on an outer, unclipped `Container` — `BackdropFilter`
/// clips its content to `borderRadius`, so a shadow applied inside it
/// would never be visible outside the card's own edge. Soft and low
/// opacity by design: "the shadow should be felt before it's seen," not
/// a hard Material-elevation drop shadow.
///
/// Deliberately not used for whole-screen backgrounds or every list row
/// — reserved for floating controls, selected states, and dialog-like
/// surfaces.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(AppRadii.lg)),
    this.padding,
    this.borderColor,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry? padding;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: palette.glassShadow.withValues(alpha: 0.10),
            blurRadius: 32,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: palette.glassBlurSigma,
            sigmaY: palette.glassBlurSigma,
          ),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: borderRadius,
              border: Border.all(
                color: borderColor ?? palette.glassBorder,
                width: 1,
              ),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color.alphaBlend(palette.glassHighlight, palette.glassFill),
                  palette.glassFill,
                ],
                stops: const [0, 0.6],
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
