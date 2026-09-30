import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/community_history_entry.dart';
import '../../domain/entities/community_session.dart';
import '../../domain/entities/participant_session_state.dart';
import '../../domain/entities/participant_status.dart';
import '../../domain/repositories/community_session_repository.dart';
import '../supabase_client_provider.dart';

const _uniqueViolation = '23505';

class SupabaseCommunitySessionRepository implements CommunitySessionRepository {
  SupabaseCommunitySessionRepository(this._clientProvider);

  final SupabaseClientProvider _clientProvider;

  @override
  Future<Result<CommunitySession>> startSession({
    required String roomId,
    required int durationSeconds,
  }) async {
    try {
      final client = await _clientProvider.client();
      final now = DateTime.now().toUtc();
      final row = await client
          .from('community_sessions')
          .insert({
            'room_id': roomId,
            'duration_seconds': durationSeconds,
            'status': 'active',
            'start_time': now.toIso8601String(),
            'end_time': now
                .add(Duration(seconds: durationSeconds))
                .toIso8601String(),
          })
          .select()
          .single();

      return Result.success(_sessionFromRow(row));
    } on PostgrestException catch (e) {
      return _fail(
        UnexpectedFailure(
          'Could not start the session: ${e.message} (code: ${e.code})',
        ),
      );
    } catch (e) {
      return _fail(NetworkFailure('Could not reach the server: $e'));
    }
  }

  @override
  Future<Result<CommunitySession?>> getActiveSession(String roomId) async {
    try {
      final client = await _clientProvider.client();
      final row = await client
          .from('community_sessions')
          .select()
          .eq('room_id', roomId)
          .eq('status', 'active')
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();

      return Result.success(row == null ? null : _sessionFromRow(row));
    } on PostgrestException catch (e) {
      return _fail(
        UnexpectedFailure(
          'Could not check for an active session: ${e.message} (code: ${e.code})',
        ),
      );
    } catch (e) {
      return _fail(NetworkFailure('Could not reach the server: $e'));
    }
  }

  @override
  Future<Result<void>> joinSession({
    required String communitySessionId,
    required String userId,
  }) async {
    try {
      final client = await _clientProvider.client();
      await client.from('participant_sessions').insert({
        'community_session_id': communitySessionId,
        'user_id': userId,
      });
      return const Result.success(null);
    } on PostgrestException catch (e) {
      // Already recorded as present for this session — harmless no-op.
      if (e.code == _uniqueViolation) return const Result.success(null);
      return _fail(
        UnexpectedFailure(
          'Could not join the session: ${e.message} (code: ${e.code})',
        ),
      );
    } catch (e) {
      return _fail(NetworkFailure('Could not reach the server: $e'));
    }
  }

  @override
  Future<Result<void>> endSessionEarly(String communitySessionId) async {
    try {
      final client = await _clientProvider.client();
      await client
          .from('community_sessions')
          .update({
            'status': 'completed',
            'end_time': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', communitySessionId);
      return const Result.success(null);
    } on PostgrestException catch (e) {
      return _fail(
        UnexpectedFailure(
          'Could not end the session: ${e.message} (code: ${e.code})',
        ),
      );
    } catch (e) {
      return _fail(NetworkFailure('Could not reach the server: $e'));
    }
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
    try {
      final client = await _clientProvider.client();
      final payload = <String, dynamic>{'state': state.toDbValue()};
      if (violationCount != null) payload['violation_count'] = violationCount;
      if (securedAt != null)
        payload['secured_at'] = securedAt.toIso8601String();
      if (completedAt != null)
        payload['completed_at'] = completedAt.toIso8601String();

      await client
          .from('participant_sessions')
          .update(payload)
          .eq('community_session_id', communitySessionId)
          .eq('user_id', userId);
      return const Result.success(null);
    } on PostgrestException catch (e) {
      return _fail(
        UnexpectedFailure(
          'Could not update participant state: ${e.message} (code: ${e.code})',
        ),
      );
    } catch (e) {
      return _fail(NetworkFailure('Could not reach the server: $e'));
    }
  }

  @override
  Future<Result<List<ParticipantStatus>>> getParticipantStates(
    String communitySessionId,
  ) async {
    try {
      final client = await _clientProvider.client();
      final rows = await client
          .from('participant_sessions')
          .select('user_id, state, violation_count, profiles(display_name)')
          .eq('community_session_id', communitySessionId)
          .order('joined_at');

      return Result.success(rows.map(_participantStatusFromRow).toList());
    } on PostgrestException catch (e) {
      return _fail(
        UnexpectedFailure(
          'Could not load participant statuses: ${e.message} (code: ${e.code})',
        ),
      );
    } catch (e) {
      return _fail(NetworkFailure('Could not reach the server: $e'));
    }
  }

  @override
  Future<Result<List<CommunityHistoryEntry>>> getMyHistory() async {
    try {
      final client = await _clientProvider.client();
      final rows = await client
          .from('participant_sessions')
          .select(
            'state, violation_count, joined_at, completed_at, community_sessions(duration_seconds, rooms(name))',
          )
          .order('joined_at', ascending: false);

      return Result.success(rows.map(_historyEntryFromRow).toList());
    } on PostgrestException catch (e) {
      return _fail(
        UnexpectedFailure(
          'Could not load your history: ${e.message} (code: ${e.code})',
        ),
      );
    } catch (e) {
      return _fail(NetworkFailure('Could not reach the server: $e'));
    }
  }

  CommunityHistoryEntry _historyEntryFromRow(Map<String, dynamic> row) {
    final session = row['community_sessions'] as Map<String, dynamic>?;
    final room = session?['rooms'] as Map<String, dynamic>?;
    return CommunityHistoryEntry(
      roomName: (room?['name'] as String?) ?? 'Unknown room',
      joinedAt: DateTime.parse(row['joined_at'] as String),
      completedAt: row['completed_at'] == null
          ? null
          : DateTime.parse(row['completed_at'] as String),
      durationSeconds: (session?['duration_seconds'] as int?) ?? 0,
      state: participantSessionStateFromDbValue(row['state'] as String),
      violationCount: row['violation_count'] as int,
    );
  }

  ParticipantStatus _participantStatusFromRow(Map<String, dynamic> row) {
    final profile = row['profiles'] as Map<String, dynamic>?;
    return ParticipantStatus(
      userId: row['user_id'] as String,
      displayName: (profile?['display_name'] as String?) ?? 'Unknown',
      state: participantSessionStateFromDbValue(row['state'] as String),
      violationCount: row['violation_count'] as int,
    );
  }

  CommunitySession _sessionFromRow(Map<String, dynamic> row) =>
      CommunitySession(
        id: row['id'] as String,
        roomId: row['room_id'] as String,
        durationSeconds: row['duration_seconds'] as int,
        status: CommunitySessionStatus.values.byName(row['status'] as String),
        startTime: row['start_time'] == null
            ? null
            : DateTime.parse(row['start_time'] as String),
        endTime: row['end_time'] == null
            ? null
            : DateTime.parse(row['end_time'] as String),
      );

  /// See `SupabaseIdentityRepository._fail`'s doc comment — same reasoning.
  Result<T> _fail<T>(AppFailure failure) {
    debugPrint('[Community] ${failure.runtimeType}: ${failure.message}');
    return Result.failure(failure);
  }
}
