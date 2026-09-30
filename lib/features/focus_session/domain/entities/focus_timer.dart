import 'package:equatable/equatable.dart';

enum FocusTimerStatus {
  /// Created but not yet started.
  idle,

  /// Counting down.
  running,

  /// Counting stopped, but not ended — can [FocusTimer.resume].
  paused,

  /// Reached zero remaining time on its own.
  completed,

  /// Ended before reaching zero, by explicit request.
  stopped,
}

/// The focus session's countdown, as a pure, immutable value.
///
/// Spec §15 requires the timer to be application/domain state, not tied to
/// a UI widget's local state — this class has zero Flutter dependency and
/// zero dependency on real elapsed time: [tick] takes the elapsed duration
/// as a parameter rather than reading a clock itself, exactly like
/// [PhysicalStateDetector] takes sensor timestamps as parameters rather
/// than calling `DateTime.now()`. That keeps it deterministic and testable
/// with a scripted sequence of ticks, and pushes the actual periodic
/// scheduling (a real `Timer.periodic`) out to whatever owns this object —
/// `FocusSessionCubit`.
///
/// Immutable by design (spec §33: "immutable state where practical"): every
/// method returns a new instance rather than mutating in place.
class FocusTimer extends Equatable {
  const FocusTimer._({
    required this.totalDuration,
    required this.remaining,
    required this.status,
  });

  factory FocusTimer.initial(Duration totalDuration) {
    assert(totalDuration > Duration.zero, 'totalDuration must be positive');
    return FocusTimer._(
      totalDuration: totalDuration,
      remaining: totalDuration,
      status: FocusTimerStatus.idle,
    );
  }

  final Duration totalDuration;
  final Duration remaining;
  final FocusTimerStatus status;

  Duration get elapsed => totalDuration - remaining;

  FocusTimer start() {
    if (status != FocusTimerStatus.idle) return this;
    return _copyWith(status: FocusTimerStatus.running);
  }

  FocusTimer pause() {
    if (status != FocusTimerStatus.running) return this;
    return _copyWith(status: FocusTimerStatus.paused);
  }

  FocusTimer resume() {
    if (status != FocusTimerStatus.paused) return this;
    return _copyWith(status: FocusTimerStatus.running);
  }

  /// Ends the countdown early. A no-op once already [FocusTimerStatus.completed]
  /// or [FocusTimerStatus.stopped] — a terminal status doesn't get overwritten.
  FocusTimer stop() {
    if (status == FocusTimerStatus.completed ||
        status == FocusTimerStatus.stopped)
      return this;
    return _copyWith(status: FocusTimerStatus.stopped);
  }

  /// Advances the countdown by [elapsed] real time. A no-op unless
  /// currently [FocusTimerStatus.running] — ticks that arrive while paused,
  /// idle, or already finished must not silently keep counting down.
  FocusTimer tick(Duration elapsed) {
    if (status != FocusTimerStatus.running) return this;
    final next = remaining - elapsed;
    if (next <= Duration.zero) {
      return _copyWith(
        remaining: Duration.zero,
        status: FocusTimerStatus.completed,
      );
    }
    return _copyWith(remaining: next);
  }

  FocusTimer _copyWith({Duration? remaining, FocusTimerStatus? status}) {
    return FocusTimer._(
      totalDuration: totalDuration,
      remaining: remaining ?? this.remaining,
      status: status ?? this.status,
    );
  }

  @override
  List<Object?> get props => [totalDuration, remaining, status];
}
