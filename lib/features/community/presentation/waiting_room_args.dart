import '../domain/entities/room.dart';

/// Navigation payload for the Waiting Room route.
///
/// [hostDurationSeconds] is only ever set when the host navigates here
/// straight from Create Room (which is the only screen that collects a
/// duration) — `null` for a participant arriving via Join Room, who has
/// no "Start Session" action to need it for.
class WaitingRoomArgs {
  const WaitingRoomArgs({
    required this.room,
    required this.currentUserId,
    this.hostDurationSeconds,
  });

  final Room room;
  final String currentUserId;
  final int? hostDurationSeconds;
}
