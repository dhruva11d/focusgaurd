import '../domain/entities/community_session.dart';
import '../domain/entities/room.dart';

/// Navigation payload for the Community Session (shared countdown) route.
class CommunitySessionArgs {
  const CommunitySessionArgs({
    required this.session,
    required this.room,
    required this.currentUserId,
  });

  final CommunitySession session;
  final Room room;
  final String currentUserId;

  bool get isHost => currentUserId == room.hostId;
}
