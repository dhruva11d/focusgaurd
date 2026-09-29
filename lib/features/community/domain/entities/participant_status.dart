import 'package:equatable/equatable.dart';

import 'participant_session_state.dart';

/// One row of the host dashboard (spec Phase 9) — a `participant_sessions`
/// row joined with its `profiles.display_name`, the read side of what
/// `ParticipantStatePublisher` writes. Mirrors `RoomParticipant`'s own
/// "joined row, not the bare membership row" reasoning.
class ParticipantStatus extends Equatable {
  const ParticipantStatus({
    required this.userId,
    required this.displayName,
    required this.state,
    required this.violationCount,
  });

  final String userId;
  final String displayName;
  final ParticipantSessionState state;
  final int violationCount;

  @override
  List<Object?> get props => [userId, displayName, state, violationCount];
}
