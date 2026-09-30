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
/// language. [onPressed] is nullable for the same reason as
/// [PrimaryActionButton]'s — `null` renders a disabled state instead of
/// callers faking it with a no-op callback.
class SecondaryActionButton extends StatefulWidget {
  const SecondaryActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.tint,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color? tint;

  @override
  State<SecondaryActionButton> createState() => _SecondaryActionButtonState();
}

class _SecondaryActionButtonState extends State<SecondaryActionButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = _enabled
        ? (widget.tint ?? palette.onSurface)
        : palette.onSurfaceFaint;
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
            height: 52,
            child: GlassSurface(
              borderRadius: const BorderRadius.all(
                Radius.circular(AppRadii.pill),
              ),
              borderColor: color.withValues(alpha: _pressed ? 0.5 : 0.3),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              child: Center(
                child: Text(
                  widget.label,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: color,
                    letterSpacing: -0.1,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
