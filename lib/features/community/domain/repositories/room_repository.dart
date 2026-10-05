import '../../../../core/error/result.dart';
import '../entities/room.dart';
import '../entities/room_participant.dart';

/// Room creation/lookup/joining (spec Part 4 "Room Model"). Deliberately
/// scoped to just the room lifecycle — no `community_sessions` reads or
/// writes belong here (spec Part 6's "Shared Session" phase).
abstract class RoomRepository {
  /// Creates a room hosted by [hostUserId], with a freshly generated
  /// unique 6-digit code, and adds the host as a `room_members` row with
  /// `role = 'host'` — two writes the RLS policies require to happen in
  /// this order (see `supabase/schema.sql`'s "Ensure host becomes a room
  /// member" note).
  Future<Result<Room>> createRoom({
    required String name,
    required String hostUserId,
  });

  /// Looks up an open room by its 6-digit code. [NotFoundFailure] if no
  /// open room matches — a closed or never-existing code look identical
  /// to a joining participant, which is the honest answer either way.
  Future<Result<Room>> findOpenRoomByCode(String code);

  /// Every room the signed-in account hosts or belongs to, newest first.
  /// Row-level security does the filtering — no caller can list rooms they
  /// have no membership in. Membership is granted once, by joining with the
  /// room code; after that the room stays here without a code.
  Future<Result<List<Room>>> listMyRooms();

  /// Adds [userId] to [roomId] as a participant.
  Future<Result<void>> joinRoom({
    required String roomId,
    required String userId,
  });

  /// The room's current roster (host + participants), for the Waiting
  /// Room screen. A one-time fetch — no live updates yet (that's a later
  /// phase, see `RoomRepository`'s own doc comment on scope).
  Future<Result<List<RoomParticipant>>> getRoster(String roomId);
}
