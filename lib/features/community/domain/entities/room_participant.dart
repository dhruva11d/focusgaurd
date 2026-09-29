import 'package:equatable/equatable.dart';

enum RoomMemberRole { host, participant }

/// One row of a room's roster — a `room_members` row joined with its
/// `profiles.display_name`, which is all the Waiting Room screen needs to
/// show (spec Part 11). Deliberately not the same type as `room_members`
/// alone: nothing in this feature needs the bare membership row without
/// a name to display alongside it.
class RoomParticipant extends Equatable {
  const RoomParticipant({
    required this.userId,
    required this.displayName,
    required this.role,
    required this.joinedAt,
  });

  final String userId;
  final String displayName;
  final RoomMemberRole role;
  final DateTime joinedAt;

  @override
  List<Object?> get props => [userId, displayName, role, joinedAt];
}
