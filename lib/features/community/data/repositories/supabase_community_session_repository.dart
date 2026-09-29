import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/community_session.dart';
import '../../domain/repositories/community_session_repository.dart';
import '../supabase_client_provider.dart';

const _uniqueViolation = '23505';

class SupabaseCommunitySessionRepository implements CommunitySessionRepository {
  SupabaseCommunitySessionRepository(this._clientProvider);

  final SupabaseClientProvider _clientProvider;

  @override
  Future<Result<CommunitySession>> startSession({required String roomId, required int durationSeconds}) async {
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
            'end_time': now.add(Duration(seconds: durationSeconds)).toIso8601String(),
          })
          .select()
          .single();

      return Result.success(_sessionFromRow(row));
    } on PostgrestException catch (e) {
      return _fail(UnexpectedFailure('Could not start the session: ${e.message} (code: ${e.code})'));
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
      return _fail(UnexpectedFailure('Could not check for an active session: ${e.message} (code: ${e.code})'));
    } catch (e) {
      return _fail(NetworkFailure('Could not reach the server: $e'));
    }
  }

  @override
  Future<Result<void>> joinSession({required String communitySessionId, required String userId}) async {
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
      return _fail(UnexpectedFailure('Could not join the session: ${e.message} (code: ${e.code})'));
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
          .update({'status': 'completed', 'end_time': DateTime.now().toUtc().toIso8601String()})
          .eq('id', communitySessionId);
      return const Result.success(null);
    } on PostgrestException catch (e) {
      return _fail(UnexpectedFailure('Could not end the session: ${e.message} (code: ${e.code})'));
    } catch (e) {
      return _fail(NetworkFailure('Could not reach the server: $e'));
    }
  }

  CommunitySession _sessionFromRow(Map<String, dynamic> row) => CommunitySession(
    id: row['id'] as String,
    roomId: row['room_id'] as String,
    durationSeconds: row['duration_seconds'] as int,
    status: CommunitySessionStatus.values.byName(row['status'] as String),
    startTime: row['start_time'] == null ? null : DateTime.parse(row['start_time'] as String),
    endTime: row['end_time'] == null ? null : DateTime.parse(row['end_time'] as String),
  );

  /// See `SupabaseIdentityRepository._fail`'s doc comment — same reasoning.
  Result<T> _fail<T>(AppFailure failure) {
    debugPrint('[Community] ${failure.runtimeType}: ${failure.message}');
    return Result.failure(failure);
  }
}
