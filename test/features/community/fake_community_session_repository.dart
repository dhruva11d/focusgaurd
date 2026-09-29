import 'package:untitled5/core/error/result.dart';
import 'package:untitled5/features/community/domain/entities/community_history_entry.dart';
import 'package:untitled5/features/community/domain/entities/community_session.dart';
import 'package:untitled5/features/community/domain/entities/participant_session_state.dart';
import 'package:untitled5/features/community/domain/entities/participant_status.dart';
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

ParticipantStatus fakeParticipantStatus({
  String userId = 'participant-1',
  String displayName = 'Participant',
  ParticipantSessionState state = ParticipantSessionState.preparing,
  int violationCount = 0,
}) => ParticipantStatus(userId: userId, displayName: displayName, state: state, violationCount: violationCount);

CommunityHistoryEntry fakeCommunityHistoryEntry({
  String roomName = 'Study Room',
  DateTime? joinedAt,
  DateTime? completedAt,
  int durationSeconds = 1500,
  ParticipantSessionState state = ParticipantSessionState.completed,
  int violationCount = 0,
}) => CommunityHistoryEntry(
  roomName: roomName,
  joinedAt: joinedAt ?? DateTime(2026, 1, 1, 10),
  completedAt: completedAt,
  durationSeconds: durationSeconds,
  state: state,
  violationCount: violationCount,
);

/// Test double for [CommunitySessionRepository].
class FakeCommunitySessionRepository implements CommunitySessionRepository {
  Result<CommunitySession> Function({required String roomId, required int durationSeconds})? startSessionResult;
  Result<CommunitySession?> Function(String roomId)? getActiveSessionResult;
  Result<void> Function({required String communitySessionId, required String userId})? joinSessionResult;
  Result<void> Function(String communitySessionId)? endSessionEarlyResult;
  Result<List<ParticipantStatus>> Function(String communitySessionId)? getParticipantStatesResult;
  Result<List<CommunityHistoryEntry>> Function()? getMyHistoryResult;
  Result<void> Function({
    required String communitySessionId,
    required String userId,
    required ParticipantSessionState state,
    int? violationCount,
    DateTime? securedAt,
    DateTime? completedAt,
  })?
  updateParticipantStateResult;

  int getActiveSessionCallCount = 0;
  int getParticipantStatesCallCount = 0;
  String? lastJoinedSessionId;
  String? lastJoinedUserId;
  String? lastEndedSessionId;
  final List<
    ({String communitySessionId, String userId, ParticipantSessionState state, int? violationCount, DateTime? securedAt, DateTime? completedAt})
  >
  updateParticipantStateCalls = [];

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

  @override
  Future<Result<void>> updateParticipantState({
    required String communitySessionId,
    required String userId,
    required ParticipantSessionState state,
    int? violationCount,
    DateTime? securedAt,
    DateTime? completedAt,
  }) async {
    updateParticipantStateCalls.add((
      communitySessionId: communitySessionId,
      userId: userId,
      state: state,
      violationCount: violationCount,
      securedAt: securedAt,
      completedAt: completedAt,
    ));
    return updateParticipantStateResult?.call(
          communitySessionId: communitySessionId,
          userId: userId,
          state: state,
          violationCount: violationCount,
          securedAt: securedAt,
          completedAt: completedAt,
        ) ??
        const Result.success(null);
  }

  @override
  Future<Result<List<ParticipantStatus>>> getParticipantStates(String communitySessionId) async {
    getParticipantStatesCallCount++;
    return getParticipantStatesResult?.call(communitySessionId) ?? const Result.success([]);
  }

  @override
  Future<Result<List<CommunityHistoryEntry>>> getMyHistory() async {
    return getMyHistoryResult?.call() ?? const Result.success([]);
  }
}
