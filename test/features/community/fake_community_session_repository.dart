import 'package:untitled5/core/error/result.dart';
import 'package:untitled5/features/community/domain/entities/community_session.dart';
import 'package:untitled5/features/community/domain/repositories/community_session_repository.dart';

CommunitySession fakeCommunitySession({
  String id = 'session-1',
  String roomId = 'room-1',
  int durationSeconds = 1500,
  CommunitySessionStatus status = CommunitySessionStatus.active,
  DateTime? startTime,
  DateTime? endTime,
}) {
  final start = startTime ?? DateTime(2026, 1, 1, 10);
  return CommunitySession(
    id: id,
    roomId: roomId,
    durationSeconds: durationSeconds,
    status: status,
    startTime: start,
    endTime: endTime ?? start.add(Duration(seconds: durationSeconds)),
  );
}

/// Test double for [CommunitySessionRepository].
class FakeCommunitySessionRepository implements CommunitySessionRepository {
  Result<CommunitySession> Function({required String roomId, required int durationSeconds})? startSessionResult;
  Result<CommunitySession?> Function(String roomId)? getActiveSessionResult;
  Result<void> Function({required String communitySessionId, required String userId})? joinSessionResult;
  Result<void> Function(String communitySessionId)? endSessionEarlyResult;

  int getActiveSessionCallCount = 0;
  String? lastJoinedSessionId;
  String? lastJoinedUserId;
  String? lastEndedSessionId;

  @override
  Future<Result<CommunitySession>> startSession({required String roomId, required int durationSeconds}) async {
    return startSessionResult?.call(roomId: roomId, durationSeconds: durationSeconds) ??
        Result.success(fakeCommunitySession(roomId: roomId, durationSeconds: durationSeconds));
  }

  @override
  Future<Result<CommunitySession?>> getActiveSession(String roomId) async {
    getActiveSessionCallCount++;
    return getActiveSessionResult?.call(roomId) ?? const Result.success(null);
  }

  @override
  Future<Result<void>> joinSession({required String communitySessionId, required String userId}) async {
    lastJoinedSessionId = communitySessionId;
    lastJoinedUserId = userId;
    return joinSessionResult?.call(communitySessionId: communitySessionId, userId: userId) ??
        const Result.success(null);
  }

  @override
  Future<Result<void>> endSessionEarly(String communitySessionId) async {
    lastEndedSessionId = communitySessionId;
    return endSessionEarlyResult?.call(communitySessionId) ?? const Result.success(null);
  }
}
