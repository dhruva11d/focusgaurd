/// Mirrors `participant_sessions.state`'s check constraint in
/// `supabase/schema.sql` exactly, including the values Phase 8 doesn't
/// write yet (`focusing`, `callActive`) — so a later phase can start using
/// them without another schema/enum migration.
enum ParticipantSessionState {
  joined,
  preparing,
  secured,
  focusing,
  violation,
  callActive,
  returnRequired,
  completed,
  left,
}

/// The DB stores snake_case (`return_required`, `call_active`); Dart enum
/// names are camelCase — this is the one place that difference is bridged.
extension ParticipantSessionStateDbValue on ParticipantSessionState {
  String toDbValue() => switch (this) {
    ParticipantSessionState.joined => 'joined',
    ParticipantSessionState.preparing => 'preparing',
    ParticipantSessionState.secured => 'secured',
    ParticipantSessionState.focusing => 'focusing',
    ParticipantSessionState.violation => 'violation',
    ParticipantSessionState.callActive => 'call_active',
    ParticipantSessionState.returnRequired => 'return_required',
    ParticipantSessionState.completed => 'completed',
    ParticipantSessionState.left => 'left',
  };
}

/// The read-side counterpart to [ParticipantSessionStateDbValue.toDbValue]
/// — used by the host dashboard (spec Phase 9) to parse rows read back
/// from `participant_sessions.state`. Falls back to [joined] for a value
/// this Dart build doesn't recognize yet (e.g. a value written by a newer
/// app version) rather than throwing — the dashboard would rather show a
/// participant as "just joined" than crash on an unrecognized row.
ParticipantSessionState participantSessionStateFromDbValue(String value) =>
    switch (value) {
      'preparing' => ParticipantSessionState.preparing,
      'secured' => ParticipantSessionState.secured,
      'focusing' => ParticipantSessionState.focusing,
      'violation' => ParticipantSessionState.violation,
      'call_active' => ParticipantSessionState.callActive,
      'return_required' => ParticipantSessionState.returnRequired,
      'completed' => ParticipantSessionState.completed,
      'left' => ParticipantSessionState.left,
      _ => ParticipantSessionState.joined,
    };
