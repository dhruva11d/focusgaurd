import 'package:flutter/material.dart';

import '../app/theme/app_motion.dart';
import '../app/theme/app_palette.dart';
import '../app/theme/app_spacing.dart';

/// The app's one tactile primary action (spec Part 19) — Start Focus,
/// Resume, Get Started, and the like. A single implementation so press
/// feedback (subtle scale + brightness) is identical everywhere rather
/// than redefined per screen.
///
/// Deliberately plain — a solid black pill with white text/icon and a
/// simple elevation shadow, no border. No blur, no translucency, no
/// highlight/gradient layers: earlier passes built this up into a full
/// layered glass recipe (blurred fill, directional inner shadow, edge
/// highlights, top stroke, bottom glow), which read as too heavy/ornate
/// here, so all of that was stripped back out in favor of this flat,
/// high-contrast look.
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

  static const _radius = BorderRadius.all(Radius.circular(AppRadii.pill));

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    // White on black regardless of theme — a deliberately fixed-contrast
    // pair, not themed via `palette`, since the fill itself is a
    // deliberately plain fixed black rather than a theme-adapted surface.
    const color = Colors.white;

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
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: _radius,
                boxShadow: [
                  BoxShadow(
                    color: palette.glassShadow.withValues(alpha: 0.1),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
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
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(color: color, letterSpacing: -0.1),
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
