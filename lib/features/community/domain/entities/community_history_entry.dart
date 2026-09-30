import 'package:equatable/equatable.dart';

import 'participant_session_state.dart';

/// One row of this device's own Community Mode history (spec Phase 11) —
/// a `participant_sessions` row joined with its `community_sessions` and
/// `rooms`, so there's a room name and duration to show alongside the
/// outcome. Unlike Personal Mode's `SessionRecord`, nothing here is
/// recorded locally: it's read straight from Supabase, since Phase 8
/// already durably publishes everything this needs
/// (`ParticipantStatePublisher`) — see `CommunitySessionRepository.getMyHistory`'s
/// doc comment.
class CommunityHistoryEntry extends Equatable {
  const CommunityHistoryEntry({
    required this.roomName,
    required this.joinedAt,
    required this.completedAt,
    required this.durationSeconds,
    required this.state,
    required this.violationCount,
  });

  final String roomName;
  final DateTime joinedAt;

  /// `null` if this session hasn't reached this device's own completion
  /// yet (still active, or the app was closed before it finished) —
  /// distinct from the *room's* session ending, which this row doesn't
  /// track.
  final DateTime? completedAt;
  final int durationSeconds;
  final ParticipantSessionState state;
  final int violationCount;

  @override
  List<Object?> get props => [
    roomName,
    joinedAt,
    completedAt,
    durationSeconds,
    state,
    violationCount,
  ];
}
