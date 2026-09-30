import 'package:flutter/material.dart';

import '../domain/entities/participant_session_state.dart';

/// Shared label/color mapping for [ParticipantSessionState] — used by both
/// the host dashboard (Phase 9's `_ParticipantDashboardSection`) and
/// Community History (Phase 11), so the two screens can't drift into
/// inconsistent wording for the same states. Mirrors
/// `format_session_record.dart`'s "shared formatting helpers" reasoning
/// for Personal Mode's history.
(String, Color) participantStatusLabel(
  ParticipantSessionState state,
  ColorScheme scheme,
) => switch (state) {
  ParticipantSessionState.joined ||
  ParticipantSessionState.preparing => ('Preparing', scheme.outline),
  ParticipantSessionState.secured ||
  ParticipantSessionState.focusing => ('Focused', scheme.primary),
  ParticipantSessionState.violation => ('Phone picked up', scheme.error),
  ParticipantSessionState.callActive => ('On a call', scheme.outline),
  ParticipantSessionState.returnRequired => ('Returning…', scheme.outline),
  ParticipantSessionState.completed => ('Completed', scheme.outline),
  ParticipantSessionState.left => ('Left', scheme.outline),
};
