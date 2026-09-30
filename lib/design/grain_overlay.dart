import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show PointMode;

import 'package:flutter/material.dart';

/// A very faint photographic grain laid over a glass or colored surface
/// (doc §13: "very subtle grain… you don't want obvious noise"). Purely
/// decorative — ignores pointers and is excluded from semantics.
///
/// The speckle pattern is generated once, in unit coordinates, and scaled
/// to whatever size it's painted at. It sits behind a [RepaintBoundary],
/// so it only repaints when its own size or opacity changes.
class GrainOverlay extends StatelessWidget {
  const GrainOverlay({super.key, this.opacity = 0.07});

  /// Alpha of the speckles. Kept low by default; the dark hero card can
  /// take slightly more than a pale surface.
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: RepaintBoundary(
            child: CustomPaint(painter: _GrainPainter(opacity)),
          ),
        ),
      ),
    );
  }
}

class _GrainPainter extends CustomPainter {
  _GrainPainter(this.opacity);

  final double opacity;

  static const _count = 1400;
  static final Float32List _light = _speckles(1);
  static final Float32List _dark = _speckles(2);

  static Float32List _speckles(int seed) {
    final random = math.Random(seed);
    final points = Float32List(_count * 2);
    for (var i = 0; i < points.length; i++) {
      points[i] = random.nextDouble();
    }
    return points;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    _draw(canvas, size, _light, Colors.white.withValues(alpha: opacity));
    _draw(canvas, size, _dark, Colors.black.withValues(alpha: opacity * 0.8));
  }

  void _draw(Canvas canvas, Size size, Float32List unit, Color color) {
    final scaled = Float32List(unit.length);
    for (var i = 0; i < unit.length; i += 2) {
      scaled[i] = unit[i] * size.width;
      scaled[i + 1] = unit[i + 1] * size.height;
    }
    canvas.drawRawPoints(
      PointMode.points,
      scaled,
      Paint()
        ..color = color
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_GrainPainter oldDelegate) =>
      oldDelegate.opacity != opacity;
}
