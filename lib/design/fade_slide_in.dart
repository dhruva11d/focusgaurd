import 'package:flutter/material.dart';

import '../app/theme/app_motion.dart';

/// A one-shot "this content has arrived" entrance: opacity 0→1 plus a
/// small upward settle. This is the doc's "Screen entrance animation"
/// (Motion §7) — fade + a subtle translation, explicitly *not* 200–300px
/// of movement — applied once per screen to its primary content block,
/// not per widget (Motion §26: "don't animate everything simultaneously
/// ... one subtle spatial cue is enough").
///
/// Typography itself must stay stable (Typography §21: "avoid constantly
/// animating font size/position" — the timer just updates, it doesn't
/// bounce). This moves the whole block once on arrival, never the text
/// on its own, and never repeats.
///
/// Skipped entirely under the OS reduced-motion setting — same
/// accessibility handling as [AmbientBackground] — and, being a
/// non-repeating [AnimationController], can't hang `pumpAndSettle()`
/// (see that class's doc comment for why that distinction matters here).
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.offset = 14,
    this.delay = Duration.zero,
  });

  final Widget child;
  final double offset;
  final Duration delay;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: AppMotion.medium);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.of(context).disableAnimations) {
      _controller.value = 1;
      return;
    }
    if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      Future<void>.delayed(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = AppMotion.mediumCurve.transform(_controller.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * widget.offset),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}
