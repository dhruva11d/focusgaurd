import 'package:flutter/material.dart';

import '../app/theme/app_motion.dart';
import '../app/theme/app_spacing.dart';
import 'colored_glass_card.dart';

/// A large tappable choice — "Personal" vs "Community," "Create a room"
/// — styled as one of the doc's "colored glass cards" (§6, via
/// [ColoredGlassCard]): a vivid, diffused multi-stop gradient rather than
/// the app's normal restrained neutral glass.
///
/// White-on-color text throughout, since these are meant to be the one
/// bold, saturated object on the screen — reserved for a genuine "pick
/// one of a few big options" moment, never repeated per list item.
class GlowActionTile extends StatefulWidget {
  const GlowActionTile({
    super.key,
    this.icon,
    this.leading,
    required this.title,
    required this.subtitle,
    required this.gradientColors,
    required this.onTap,
  }) : assert(icon != null || leading != null, 'Provide icon or leading');

  final IconData? icon;

  /// Overrides [icon] for the one tile ("Community") whose best glyph
  /// isn't in Material Icons — a builder, not a prebuilt widget, so it
  /// still gets tinted the same fixed white every [icon] tile uses.
  final Widget Function(Color color)? leading;
  final String title;
  final String subtitle;
  final List<Color> gradientColors;
  final VoidCallback onTap;

  @override
  State<GlowActionTile> createState() => _GlowActionTileState();
}

class _GlowActionTileState extends State<GlowActionTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.98 : 1,
        duration: AppMotion.fast,
        curve: AppMotion.fastCurve,
        child: ColoredGlassCard(
          gradientColors: widget.gradientColors,
          child: Row(
            children: [
              widget.leading?.call(Colors.white) ??
                  Icon(widget.icon, color: Colors.white, size: 28),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: Theme.of(
                        context,
                      ).textTheme.titleMedium?.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.subtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: Colors.white.withValues(alpha: 0.85),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
