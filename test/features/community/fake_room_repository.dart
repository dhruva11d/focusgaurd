import 'package:untitled5/core/error/result.dart';
import 'package:untitled5/features/community/domain/entities/room.dart';
import 'package:untitled5/features/community/domain/entities/room_participant.dart';
import 'package:untitled5/features/community/domain/repositories/room_repository.dart';

Room fakeRoom({String id = 'room-1', String code = '482913', String name = 'Test Room', String hostId = 'host-1'}) {
  return Room(id: id, code: code, name: name, hostId: hostId, status: RoomStatus.open, createdAt: DateTime(2026, 1, 1));
}

/// Test double for [RoomRepository].
class FakeRoomRepository implements RoomRepository {
  Result<Room> Function({required String name, required String hostUserId})? createRoomResult;
  Result<Room> Function(String code)? findOpenRoomByCodeResult;
  Result<void> Function({required String roomId, required String userId})? joinRoomResult;
  Result<List<RoomParticipant>> Function(String roomId)? getRosterResult;
  Result<List<Room>> Function()? listMyRoomsResult;

  String? lastCreatedRoomHostId;
  String? lastJoinedRoomId;
  String? lastJoinedUserId;

  @override
  Future<Result<Room>> createRoom({required String name, required String hostUserId}) async {
    lastCreatedRoomHostId = hostUserId;
    return createRoomResult?.call(name: name, hostUserId: hostUserId) ??
        Result.success(fakeRoom(name: name, hostId: hostUserId));
  }

  @override
  Future<Result<List<Room>>> listMyRooms() async {
    return listMyRoomsResult?.call() ?? const Result.success([]);
  }

  @override
  Future<Result<Room>> findOpenRoomByCode(String code) async {
    return findOpenRoomByCodeResult?.call(code) ?? Result.success(fakeRoom(code: code));
  }

  @override
  Future<Result<void>> joinRoom({required String roomId, required String userId}) async {
    lastJoinedRoomId = roomId;
    lastJoinedUserId = userId;
    return joinRoomResult?.call(roomId: roomId, userId: userId) ?? const Result.success(null);
  }

  @override
  Future<Result<List<RoomParticipant>>> getRoster(String roomId) async {
    return getRosterResult?.call(roomId) ?? const Result.success([]);
  }
}
