import '../../../../core/error/result.dart';
import '../entities/community_session.dart';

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
  Future<Result<CommunitySession>> startSession({required String roomId, required int durationSeconds});

  /// The room's current active session, or `null` (not a failure) if the
  /// host hasn't started one yet — used both for the Waiting Room's
  /// initial load and its participant-side polling.
  Future<Result<CommunitySession?>> getActiveSession(String roomId);

  /// Records that [userId] is present for [communitySessionId] — each
  /// device inserts its own row (RLS only allows a participant to write
  /// their own), never the host bulk-creating rows for everyone. Matches
  /// "one shared session, many independent local engines."
  Future<Result<void>> joinSession({required String communitySessionId, required String userId});

  /// Host-only: ends the session early — `status = 'completed'`,
  /// `end_time = now()`, which legitimately lands before
  /// `start_time + duration` (see `supabase/schema.sql`'s ordering-only
  /// check constraint).
  Future<Result<void>> endSessionEarly(String communitySessionId);
}
