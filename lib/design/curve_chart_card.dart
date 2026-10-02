import 'package:flutter/material.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_palette.dart';
import '../app/theme/app_spacing.dart';
import 'hero_card.dart';
import 'vuesax_icons.dart';

/// The reference stats screen's hero: a dark smoky-glass card holding a
/// smooth weekly curve with a marker on the selected day, a row of
/// S M T W T F S chips, and a "‹ Jun 6 – Jun 12 ›" range control.
///
/// Purely presentational — the owner holds the selected day and week and
/// feeds values in. It is the screen's one [HeroCard]; everything else
/// around it should stay light.
class CurveChartCard extends StatelessWidget {
  const CurveChartCard({
    super.key,
    required this.title,
    required this.selectedValueLabel,
    required this.values,
    required this.selectedIndex,
    required this.onDaySelected,
    required this.rangeLabel,
    required this.onPreviousWeek,
    required this.onNextWeek,
  }) : assert(values.length == 7);

  final String title;

  /// The selected day's value, shown top-right (e.g. "42m").
  final String selectedValueLabel;

  /// One value per day, Sunday first. Only relative size matters.
  final List<double> values;
  final int selectedIndex;
  final ValueChanged<int> onDaySelected;
  final String rangeLabel;

  /// Null disables the matching chevron (no earlier history / already on
  /// the current week).
  final VoidCallback? onPreviousWeek;
  final VoidCallback? onNextWeek;

  static const _days = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
  static const _dayNames = [
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    return HeroCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // The cool teal light pooling at the bottom of the card in the
          // reference; purely atmospheric.
          Positioned(
            left: -AppSpacing.lg,
            right: -AppSpacing.lg,
            bottom: -AppSpacing.md - 40,
            height: 200,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [
                      AppColors.mistySkyLight.withValues(alpha: 0.55),
                      AppColors.mistySkyLight.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: textTheme.titleMedium?.copyWith(
                        color: palette.heroOnSurface,
                      ),
                    ),
                  ),
                  Text(
                    selectedValueLabel,
                    style: textTheme.titleMedium?.copyWith(
                      color: palette.heroOnSurface,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Semantics(
                label:
                    '$title, ${_dayNames[selectedIndex]}: $selectedValueLabel',
                child: SizedBox(
                  height: 120,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _CurvePainter(
                      values: values,
                      selectedIndex: selectedIndex,
                      color: palette.heroOnSurface,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 0; i < 7; i++)
                    _DayChip(
                      letter: _days[i],
                      name: _dayNames[i],
                      selected: i == selectedIndex,
                      onTap: () => onDaySelected(i),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _RangeArrow(
                    icon: (size, color) => ImageIcon(
                      const AssetImage(VuesaxIcons.arrowLeft),
                      size: size,
                      color: color,
                    ),
                    semanticLabel: 'Previous week',
                    onTap: onPreviousWeek,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Text(
                      rangeLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(
                        color: palette.heroOnSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _RangeArrow(
                    icon: (size, color) => ImageIcon(
                      const AssetImage(VuesaxIcons.arrowRight),
                      size: size,
                      color: color,
                    ),
                    semanticLabel: 'Next week',
                    onTap: onNextWeek,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.letter,
    required this.name,
    required this.selected,
    required this.onTap,
  });

  final String letter;
  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          // The visible chip is 34px; the padding brings the touch target
          // to 44 without widening the row beyond its 7-across fit.
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? Colors.white : Colors.transparent,
              border: Border.all(
                color: Colors.white.withValues(alpha: selected ? 0 : 0.25),
              ),
            ),
            child: Text(
              letter,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: selected
                    ? AppColors.heroSurfaceLight
                    : palette.heroOnSurface.withValues(alpha: 0.6),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RangeArrow extends StatelessWidget {
  const _RangeArrow({
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
  });

  /// A [VuesaxIcons] arrow glyph (via `ImageIcon`) rather than a Material
  /// chevron — this is an actual week-pager ("go to the previous/next
  /// week"), not a list row's disclosure indicator, so an arrow is the
  /// more accurate metaphor here even though other rows elsewhere in the
  /// app keep Material's chevron for that different meaning.
  final Widget Function(double size, Color color) icon;
  final String semanticLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: semanticLabel,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: icon(
            20,
            palette.heroOnSurface.withValues(
              alpha: onTap == null ? 0.25 : 0.8,
            ),
          ),
        ),
      ),
    );
  }
}

/// Smooth Catmull-Rom curve through one point per day (x-aligned with the
/// day chips beneath), solid up to the selected day and dotted after it,
/// with a haloed marker and a dashed guide down to the baseline.
class _CurvePainter extends CustomPainter {
  _CurvePainter({
    required this.values,
    required this.selectedIndex,
    required this.color,
  });

  final List<double> values;
  final int selectedIndex;
  final Color color;

  static const _topInset = 14.0;
  static const _bottomInset = 16.0;

  @override
  void paint(Canvas canvas, Size size) {
    final baseline = size.height - _bottomInset;
    final usable = baseline - _topInset;
    final peak = values.fold<double>(0, (m, v) => v > m ? v : m);
    final slot = size.width / 7;

    double yFor(double v) =>
        peak <= 0 ? baseline : baseline - (v / peak) * usable;

    final days = [
      for (var i = 0; i < 7; i++) Offset((i + 0.5) * slot, yFor(values[i])),
    ];
    // Flat lead-in/lead-out so the line runs edge to edge like the
    // reference; index of day i in this list is i + 1.
    final points = [
      Offset(0, days.first.dy),
      ...days,
      Offset(size.width, days.last.dy),
    ];

    final dashPaint = Paint()
      ..color = color.withValues(alpha: 0.3)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    _drawDashed(
      canvas,
      Path()
        ..moveTo(0, baseline)
        ..lineTo(size.width, baseline),
      dashPaint,
      dash: 2,
      gap: 4,
    );

    final solid = Path()..moveTo(points.first.dx, points.first.dy);
    final dotted = Path();
    final split = selectedIndex + 1;
    for (var i = 0; i < points.length - 1; i++) {
      final p0 = points[i == 0 ? 0 : i - 1];
      final p1 = points[i];
      final p2 = points[i + 1];
      final p3 = points[i + 2 >= points.length ? points.length - 1 : i + 2];
      final c1 = p1 + (p2 - p0) / 6;
      final c2 = p2 - (p3 - p1) / 6;
      if (i < split) {
        solid.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
      } else {
        if (i == split) dotted.moveTo(p1.dx, p1.dy);
        dotted.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
      }
    }

    canvas.drawPath(
      solid,
      Paint()
        ..color = color
        ..strokeWidth = 1.6
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    _drawDashed(
      canvas,
      dotted,
      Paint()
        ..color = color.withValues(alpha: 0.6)
        ..strokeWidth = 1.4
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
      dash: 1.5,
      gap: 4,
    );

    final marker = days[selectedIndex];
    _drawDashed(
      canvas,
      Path()
        ..moveTo(marker.dx, marker.dy)
        ..lineTo(marker.dx, baseline),
      dashPaint,
      dash: 2,
      gap: 3,
    );
    canvas.drawCircle(
      marker,
      13,
      Paint()..color = color.withValues(alpha: 0.16),
    );
    canvas.drawCircle(
      marker,
      13,
      Paint()
        ..color = color.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    canvas.drawCircle(marker, 3, Paint()..color = color);
  }

  static void _drawDashed(
    Canvas canvas,
    Path path,
    Paint paint, {
    required double dash,
    required double gap,
  }) {
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = distance + dash;
        canvas.drawPath(
          metric.extractPath(
            distance,
            end > metric.length ? metric.length : end,
          ),
          paint,
        );
        distance = end + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_CurvePainter old) =>
      old.selectedIndex != selectedIndex ||
      old.color != color ||
      !_sameValues(old.values, values);

  static bool _sameValues(List<double> a, List<double> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
