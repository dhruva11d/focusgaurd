import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app/theme/app_motion.dart';
import 'colored_glass_card.dart';

/// A small vivid metric pill — label, a dot-matrix value, and an optional
/// change badge — from the reference stats screen. Built on
/// [ColoredGlassCard], so it shares the colored-glass blur, highlight and
/// grain; only the gradient and the compact stadium shape differ.
///
/// Meant for a small 2×2-style grid of secondary metrics under a hero
/// chart, not a repeated per-row treatment.
class StatPill extends StatelessWidget {
  const StatPill({
    super.key,
    required this.label,
    required this.value,
    required this.gradientColors,
    this.unit,
    this.changePercent,
  });

  final String label;
  final String value;
  final String? unit;
  final List<Color> gradientColors;

  /// Change versus the previous period. Null hides the badge.
  final int? changePercent;

  static const _radius = BorderRadius.all(Radius.circular(44));

  @override
  Widget build(BuildContext context) {
    final change = changePercent;
    return Semantics(
      container: true,
      label:
          '$label ${unit == null ? value : '$value $unit'}'
          '${change == null ? '' : ', ${_changeText(change)}'}',
      child: ExcludeSemantics(
        child: ColoredGlassCard(
          gradientColors: gradientColors,
          borderRadius: _radius,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: SizedBox(
            height: 60,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: value,
                                style: GoogleFonts.dotGothic16(
                                  fontSize: 26,
                                  color: Colors.white,
                                ),
                              ),
                              if (unit != null)
                                TextSpan(
                                  text: ' $unit',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: Colors.white.withValues(
                                          alpha: 0.75,
                                        ),
                                      ),
                                ),
                            ],
                          ),
                          maxLines: 1,
                        ),
                      ),
                    ),
                    if (change != null) ...[
                      const SizedBox(width: 6),
                      _ChangeBadge(text: _changeText(change)),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _changeText(int percent) {
    final arrow = percent > 0
        ? '↑'
        : percent < 0
        ? '↓'
        : '';
    return '$arrow ${percent.abs()}%'.trim();
  }
}

class _ChangeBadge extends StatelessWidget {
  const _ChangeBadge({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.6)),
        color: Colors.white.withValues(alpha: 0.12),
      ),
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.labelSmall?.copyWith(color: Colors.white, fontSize: 11),
      ),
    );
  }
}

/// The plain white "+" pill that sits in the stat-pill grid — a quiet,
/// high-contrast counterpart to the colored pills, used here as the
/// "start a new session" shortcut.
class AddPill extends StatefulWidget {
  const AddPill({super.key, required this.onTap, required this.semanticLabel});

  final VoidCallback onTap;
  final String semanticLabel;

  @override
  State<AddPill> createState() => _AddPillState();
}

class _AddPillState extends State<AddPill> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.97 : 1,
          duration: AppMotion.fast,
          curve: AppMotion.fastCurve,
          child: Container(
            // Matches a StatPill's natural height (60 content + 28 padding
            // + 2 border).
            height: 90,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.92),
              borderRadius: const BorderRadius.all(Radius.circular(44)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.10),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.add_rounded,
              size: 26,
              color: Color(0xFF202434),
            ),
          ),
        ),
      ),
    );
  }
}
