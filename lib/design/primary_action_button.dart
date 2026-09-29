import 'package:flutter/material.dart';

import '../app/theme/app_motion.dart';
import '../app/theme/app_palette.dart';
import '../app/theme/app_spacing.dart';
import 'glass_surface.dart';

/// The app's one tactile, glass primary action (spec Part 19) — Start
/// Focus, Resume, Get Started, and the like. A single implementation so
/// press feedback (subtle scale + brightness) is identical everywhere
/// rather than redefined per screen.
///
/// The scale animation is bounded and only runs while a finger is down —
/// never a repeating/ambient animation — so it can never interact with
/// `pumpAndSettle()` (see `AmbientBackground`'s doc comment for why that
/// distinction matters in this codebase).
class PrimaryActionButton extends StatefulWidget {
  const PrimaryActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;

  @override
  State<PrimaryActionButton> createState() => _PrimaryActionButtonState();
}

class _PrimaryActionButtonState extends State<PrimaryActionButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onPressed,
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1,
        duration: AppMotion.fast,
        curve: AppMotion.fastCurve,
        child: SizedBox(
          width: double.infinity,
          height: 56,
          child: GlassSurface(
            borderRadius: const BorderRadius.all(Radius.circular(AppRadii.pill)),
            borderColor: palette.accent.withValues(alpha: _pressed ? 0.55 : 0.35),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.icon != null) ...[
                    Icon(widget.icon, size: 20, color: palette.accent),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  Text(
                    widget.label,
                    style: Theme.of(
                      context,
                    ).textTheme.titleMedium?.copyWith(color: palette.accent, letterSpacing: -0.1),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
