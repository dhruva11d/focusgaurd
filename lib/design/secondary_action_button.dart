import 'package:flutter/material.dart';

import '../app/theme/app_motion.dart';
import '../app/theme/app_palette.dart';
import '../app/theme/app_spacing.dart';
import 'glass_surface.dart';

/// A lower-emphasis tactile action — "End Session," "Keep Going" — same
/// glass-and-press-feedback recipe as [PrimaryActionButton] but muted
/// rather than accent-colored, so it reads as secondary without needing a
/// visually louder outline/card treatment.
///
/// [tint] lets a specific action borrow a semantic color (e.g. the
/// violation red for a "Stop Alarm" action) while keeping the same shape
/// language.
class SecondaryActionButton extends StatefulWidget {
  const SecondaryActionButton({super.key, required this.label, required this.onPressed, this.tint});

  final String label;
  final VoidCallback onPressed;
  final Color? tint;

  @override
  State<SecondaryActionButton> createState() => _SecondaryActionButtonState();
}

class _SecondaryActionButtonState extends State<SecondaryActionButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = widget.tint ?? palette.onSurface;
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
          height: 52,
          child: GlassSurface(
            borderRadius: const BorderRadius.all(Radius.circular(AppRadii.pill)),
            borderColor: color.withValues(alpha: _pressed ? 0.5 : 0.3),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: Center(
              child: Text(
                widget.label,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(color: color, letterSpacing: -0.1),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
