import '../../../../core/error/result.dart';
import '../entities/community_history_entry.dart';
import '../entities/community_session.dart';
import '../entities/participant_session_state.dart';
import '../entities/participant_status.dart';

/// The shared session state machine (spec Phase 6: "WAITING → READY →
/// STARTED → ACTIVE → COMPLETED"). READY/STARTED aren't modeled as
/// separate persisted states here — there's no "participants ready" signal
/// built yet (that needs the local Focus Engine connected first, spec
/// Phase 7), so starting a session is a single atomic transition straight
/// to `active` with [CommunitySession.startTime]/[CommunitySession.endTime]
/// set together.
///
/// Deliberately still has no sensor/physical-state awareness — spec Phase
/// 6 explicitly comes "before implementing the sensor integration."
abstract class CommunitySessionRepository {
  /// Host-only (enforced by RLS, not just this signature): creates the
  /// room's session with `start_time = now()`,
  /// `end_time = now() + durationSeconds`.
  Future<Result<CommunitySession>> startSession({
    required String roomId,
    required int durationSeconds,
  });

  /// The room's current active session, or `null` (not a failure) if the
  /// host hasn't started one yet — used both for the Waiting Room's
  /// initial load and its participant-side polling.
  Future<Result<CommunitySession?>> getActiveSession(String roomId);

  /// Records that [userId] is present for [communitySessionId] — each
  /// device inserts its own row (RLS only allows a participant to write
  /// their own), never the host bulk-creating rows for everyone. Matches
  /// "one shared session, many independent local engines."
  Future<Result<void>> joinSession({
    required String communitySessionId,
    required String userId,
  });

  /// Host-only: ends the session early — `status = 'completed'`,
  /// `end_time = now()`, which legitimately lands before
  /// `start_time + duration` (see `supabase/schema.sql`'s ordering-only
  /// check constraint).
  Future<Result<void>> endSessionEarly(String communitySessionId);

  /// Publishes this device's own *meaningful* local monitoring state
  /// (spec Phase 8) — the caller decides what counts as meaningful (a
  /// `CommunityFocusMonitorCubit` status transition, not a raw sensor
  /// reading); this method just writes whatever it's given. RLS only
  /// allows a participant to update their own row, so this can never
  /// touch another participant's state.
  ///
  /// [violationCount] is written on every call as a cheap way to keep it
  /// in sync; [securedAt]/[completedAt] are only sent when the caller
  /// actually wants that column set (first arrival at `secured`, session
  /// completion) — passing `null` leaves the existing column untouched.
  Future<Result<void>> updateParticipantState({
    required String communitySessionId,
    required String userId,
    required ParticipantSessionState state,
    int? violationCount,
    DateTime? securedAt,
    DateTime? completedAt,
  });

  /// The host dashboard's data (spec Phase 9): every participant's
  /// currently-published state for [communitySessionId], including the
  /// host's own row — the caller decides whether to filter that out (the
  /// host already sees their own status elsewhere on screen). RLS scopes
  /// this to hosts only (`the host can read all participant rows in their
  /// room`); a non-host calling this gets an empty list back, not a
  /// failure, since Postgres RLS silently filters rows rather than
  /// erroring.
  Future<Result<List<ParticipantStatus>>> getParticipantStates(
    String communitySessionId,
  );

  /// This device's own history across every room it's participated in
  /// (spec Phase 11), newest first — every `participant_sessions` row for
  /// the current identity, joined with its `community_sessions`/`rooms`
  /// for context. No explicit user filter here: RLS ("a participant can
  /// read their own session row") already scopes this to `auth.uid()`,
  /// so there's nothing else to pass — unlike [getParticipantStates],
  /// which needs a room-scoping id because a host can see *other*
  /// people's rows there.
  Future<Result<List<CommunityHistoryEntry>>> getMyHistory();
}
