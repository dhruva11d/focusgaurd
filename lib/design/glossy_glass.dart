import 'dart:ui';

import 'package:flutter/material.dart';

import '../app/theme/app_palette.dart';

/// A small, flat glass surface — a faint shadow, a frosted
/// [BackdropFilter] core, and a thin hairline border. Deliberately plain:
/// no gradient bezel, no specular glint, no "bead of water" bulge — just
/// enough glass to read as material, generalized over [shape]/
/// [borderRadius] so the same simple recipe serves both a circular puck
/// and a pill-shaped chip that grows to fit a label.
class GlossyGlass extends StatelessWidget {
  const GlossyGlass({
    super.key,
    required this.child,
    this.shape = BoxShape.rectangle,
    this.borderRadius,
  }) : assert(
         shape == BoxShape.circle || borderRadius != null,
         'borderRadius is required when shape is not BoxShape.circle',
       );

  final Widget child;
  final BoxShape shape;

  /// Used only when [shape] is [BoxShape.rectangle].
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Stack(
      alignment: Alignment.center,
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: shape,
              borderRadius: shape == BoxShape.circle ? null : borderRadius,
              boxShadow: [
                BoxShadow(
                  color: palette.glassShadow.withValues(alpha: 0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
          ),
        ),
        Positioned.fill(
          child: _ShapeClip(
            shape: shape,
            borderRadius: borderRadius,
            child: BackdropFilter(
              filter: ImageFilter.blur(
                sigmaX: palette.glassBlurSigma,
                sigmaY: palette.glassBlurSigma,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: shape,
                  borderRadius: shape == BoxShape.circle
                      ? null
                      : borderRadius,
                  color: palette.glassFill,
                  border: Border.all(color: palette.glassBorder, width: 1),
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _ShapeClip extends StatelessWidget {
  const _ShapeClip({
    required this.shape,
    required this.borderRadius,
    required this.child,
  });

  final BoxShape shape;
  final BorderRadius? borderRadius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return shape == BoxShape.circle
        ? ClipOval(child: child)
        : ClipRRect(borderRadius: borderRadius!, child: child);
  }
}
