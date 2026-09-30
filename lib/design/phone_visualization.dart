import 'package:flutter/material.dart';

import '../app/theme/app_motion.dart';
import '../app/theme/app_palette.dart';

/// What [PhoneVisualization] communicates — a presentation-only vocabulary
/// mapped from real application state by each screen, never invented
/// independently of it (spec Part 21: "The animation must reflect real
/// application state").
enum PhoneVisualState {
  /// Waiting to be placed face-down; not yet protected.
  waiting,

  /// Face-down but motion hasn't settled long enough to trust yet.
  stabilizing,

  /// Face-down, stable, protected.
  secure,

  /// A call is active — protection intentionally suspended, not violated.
  call,

  /// Meaningful movement detected during a protected session.
  violation,
}

/// The app's signature element (spec Part 21) — a minimal phone glyph
/// whose color, glow, and icon communicate the current physical/session
/// state at a glance, without ever exposing a raw sensor number.
///
/// Every transition is a **bounded** [AnimatedContainer]/[AnimatedScale]
/// triggered by [state] changing — never a repeating/looping animation.
/// A looping "pulse while violated" was considered and rejected: violation
/// is exactly the state most likely to be held during a `pumpAndSettle()`
/// in tests (e.g. "pickup shows the Violation screen" in
/// `focus_session_flow_test.dart`), and this project has already hit the
/// perpetual-animation-vs-`pumpAndSettle` bug three times (see
/// `AmbientBackground`'s doc comment). The one-shot scale-in on entering
/// violation communicates urgency at the moment of transition instead,
/// and settles immediately after.
class PhoneVisualization extends StatelessWidget {
  const PhoneVisualization({super.key, required this.state, this.size = 168});

  final PhoneVisualState state;
  final double size;

  Color _stateColor(AppPalette palette) => switch (state) {
    PhoneVisualState.waiting => palette.onSurfaceFaint,
    PhoneVisualState.stabilizing => palette.pending,
    PhoneVisualState.secure => palette.secure,
    PhoneVisualState.call => palette.onSurfaceMuted,
    PhoneVisualState.violation => palette.violation,
  };

  IconData _stateIcon() => switch (state) {
    PhoneVisualState.waiting => Icons.screen_rotation_alt_outlined,
    PhoneVisualState.stabilizing => Icons.hourglass_top_rounded,
    PhoneVisualState.secure => Icons.check_rounded,
    PhoneVisualState.call => Icons.call_rounded,
    PhoneVisualState.violation => Icons.priority_high_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = _stateColor(palette);
    final width = size * 0.56;
    final height = size;

    return TweenAnimationBuilder<double>(
      // A one-shot 0→1 entrance driven purely by `state` changing (via the
      // key below), not a loop — see this class's doc comment.
      key: ValueKey(state),
      tween: Tween(
        begin: state == PhoneVisualState.violation ? 0.85 : 1,
        end: 1,
      ),
      duration: AppMotion.expressive,
      curve: AppMotion.expressiveCurve,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: AnimatedContainer(
        duration: AppMotion.expressive,
        curve: AppMotion.expressiveCurve,
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          color: Color.alphaBlend(
            color.withValues(alpha: 0.08),
            palette.surface,
          ),
          border: Border.all(color: color.withValues(alpha: 0.55), width: 1.4),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.22),
              blurRadius: 36,
              spreadRadius: -6,
            ),
          ],
        ),
        child: Center(
          child: AnimatedSwitcher(
            duration: AppMotion.medium,
            child: Icon(
              _stateIcon(),
              key: ValueKey(state),
              color: color,
              size: 34,
            ),
          ),
        ),
      ),
    );
  }
}
