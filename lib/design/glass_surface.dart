import 'dart:ui';

import 'package:flutter/material.dart';

import '../app/theme/app_palette.dart';
import '../app/theme/app_spacing.dart';

/// A single piece of "Liquid Glass" — blurred backdrop, low-opacity fill
/// with a soft top-edge highlight (light catching the material's upper
/// edge), and a hairline border. This is the *only* place glass's visual
/// recipe is defined; every glass control in the app builds on this
/// rather than reimplementing blur/opacity per widget (spec Part 8: glass
/// tuning values "should be consistent across the application").
///
/// Deliberately not used for whole-screen backgrounds or every list row
/// (spec Part 5) — reserved for floating controls, selected states, and
/// dialog-like surfaces.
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
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: palette.glassBlurSigma, sigmaY: palette.glassBlurSigma),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            border: Border.all(color: borderColor ?? palette.glassBorder, width: 1),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color.alphaBlend(palette.glassHighlight, palette.glassFill), palette.glassFill],
              stops: const [0, 0.6],
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
