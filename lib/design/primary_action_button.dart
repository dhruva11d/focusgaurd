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
/// [onPressed] is nullable — passing `null` renders a disabled state
/// (dimmed, no press feedback, no tap) rather than every call site having
/// to fake disabling with a no-op callback.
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
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  State<PrimaryActionButton> createState() => _PrimaryActionButtonState();
}

class _PrimaryActionButtonState extends State<PrimaryActionButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = _enabled ? palette.accent : palette.onSurfaceFaint;

    return GestureDetector(
      onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: _enabled ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: _enabled ? () => setState(() => _pressed = false) : null,
      onTap: widget.onPressed,
      child: AnimatedOpacity(
        opacity: _enabled ? 1 : 0.45,
        duration: AppMotion.fast,
        curve: AppMotion.fastCurve,
        child: AnimatedScale(
          scale: _pressed ? 0.97 : 1,
          duration: AppMotion.fast,
          curve: AppMotion.fastCurve,
          child: SizedBox(
            width: double.infinity,
            height: 56,
            child: GlassSurface(
              borderRadius: const BorderRadius.all(
                Radius.circular(AppRadii.pill),
              ),
              borderColor: color.withValues(alpha: _pressed ? 0.55 : 0.35),
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.icon != null) ...[
                      Icon(widget.icon, size: 20, color: color),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    Text(
                      widget.label,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: color,
                        letterSpacing: -0.1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
