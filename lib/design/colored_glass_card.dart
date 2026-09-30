import 'dart:ui';

import 'package:flutter/material.dart';

import '../app/theme/app_spacing.dart';
import 'grain_overlay.dart';

/// The shared material for doc §6's "colored glass cards" — a vivid,
/// diffused multi-stop gradient ("colored light trapped inside
/// translucent glass"), an organic asymmetric radius instead of a plain
/// rounded rectangle, backdrop blur, and a soft light-catching highlight
/// in the upper-left corner, the way real glass actually reflects.
///
/// One shared recipe so every vivid accent card in the app — a big
/// tappable choice, a single hero metric — builds on the same visual
/// language rather than reimplementing the gradient/blur/shadow stack
/// per screen. Reserved for the one or two cards a screen means to make
/// bold; never a repeated per-item treatment across a list.
class ColoredGlassCard extends StatelessWidget {
  const ColoredGlassCard({
    super.key,
    required this.gradientColors,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.borderRadius = _defaultRadius,
  });

  final List<Color> gradientColors;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;

  static const _defaultRadius = BorderRadius.only(
    topLeft: Radius.circular(44),
    topRight: Radius.circular(28),
    bottomLeft: Radius.circular(28),
    bottomRight: Radius.circular(48),
  );

  @override
  Widget build(BuildContext context) {
    final deepest = gradientColors.last;
    return Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: deepest.withValues(alpha: 0.35),
            blurRadius: 36,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: borderRadius,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.3),
                width: 1,
              ),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: gradientColors,
              ),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const GrainOverlay(),
                Positioned(
                  top: -12,
                  left: -12,
                  child: IgnorePointer(
                    child: Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            Colors.white.withValues(alpha: 0.45),
                            Colors.white.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(padding: padding, child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
