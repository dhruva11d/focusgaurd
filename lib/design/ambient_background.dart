import 'package:flutter/material.dart';

import '../app/theme/app_palette.dart';

/// The dark, dimensional environment every screen sits on (spec Part 6) —
/// a near-black/charcoal base with two soft, low-opacity radial glows
/// (blue upper-left, violet lower-right) suggesting depth and ambient
/// light rather than a flat fill.
///
/// Deliberately **not animated**. A continuously-drifting glow was the
/// original design intent (spec: "extremely slow environmental
/// movement"), but this app's widget-test suite relies on
/// `pumpAndSettle()` pervasively — an always-repeating `AnimationController`
/// behind every screen would make every one of those calls hang, the same
/// "perpetual animation vs. `pumpAndSettle`" bug class already hit three
/// times in this project's history (indeterminate spinners in Phases
/// 4/9/10, and the progress-ring `TweenAnimationBuilder` in Phase 11 —
/// see `active_focus_view.dart`'s doc comment). A static composition reads
/// as atmospheric without that cost; true drift would need every screen's
/// tests rewritten off `pumpAndSettle`, which is not a trade this redesign
/// makes unilaterally.
class AmbientBackground extends StatelessWidget {
  const AmbientBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(color: palette.background),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -140,
            left: -120,
            child: _Glow(color: palette.glowBlue, diameter: 420),
          ),
          Positioned(
            bottom: -160,
            right: -140,
            child: _Glow(color: palette.glowViolet, diameter: 460),
          ),
          child,
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.color, required this.diameter});

  final Color color;
  final double diameter;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: diameter,
        height: diameter,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withValues(alpha: 0.16), color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}
