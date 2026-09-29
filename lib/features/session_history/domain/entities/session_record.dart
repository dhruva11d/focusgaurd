import 'package:equatable/equatable.dart';

import 'session_outcome.dart';

/// A single completed-or-cancelled focus session, as recorded for history
/// (spec §25/§26). Written once, when a session ends — never mutated.
class SessionRecord extends Equatable {
  const SessionRecord({
    required this.startedAt,
    required this.totalDuration,
    required this.focusedDuration,
    required this.outcome,
    required this.violationCount,
    required this.callExemptionCount,
  });

  final DateTime startedAt;
  final Duration totalDuration;

  /// How much of [totalDuration] was actually focused before the session
  /// ended — equal to [totalDuration] for a fully completed session, less
  /// for one cancelled early.
  final Duration focusedDuration;

  final SessionOutcome outcome;
  final int violationCount;
  final int callExemptionCount;

  bool get wasInterrupted => violationCount > 0;

  @override
  List<Object?> get props => [
    startedAt,
    totalDuration,
    focusedDuration,
    outcome,
    violationCount,
    callExemptionCount,
  ];
}
