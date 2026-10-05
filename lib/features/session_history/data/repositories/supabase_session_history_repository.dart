import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/error/result.dart';
import '../../../community/data/supabase_client_provider.dart';
import '../../domain/entities/session_outcome.dart';
import '../../domain/entities/session_record.dart';
import '../../domain/repositories/session_history_repository.dart';
import 'pending_session_store.dart';

/// Personal session history, stored on the server per account, with a
/// device-local outbox for sessions finished while offline.
///
/// Every finished session is written to the outbox first, then uploaded.
/// Uploads are idempotent (see `client_id` in `005_offline_sync.sql`), so a
/// retry can't duplicate a session. Sync runs right after a session ends,
/// when the app opens or comes to the foreground, and when connectivity
/// returns while the app is open. Nothing syncs while the app is closed.
class SupabaseSessionHistoryRepository implements SessionHistoryRepository {
  SupabaseSessionHistoryRepository(this._clientProvider, this._store);

  final SupabaseClientProvider _clientProvider;
  final PendingSessionStore _store;
  bool _syncing = false;

  @override
  Future<void> record(SessionRecord record) async {
    try {
      final client = await _clientProvider.client();
      final userId = client.auth.currentUser?.id;
      if (userId == null) {
        debugPrint('[History] no signed-in account; session not saved');
        return;
      }
      await _store.add(
        PendingSession(
          clientId: '$userId:${record.startedAt.toUtc().microsecondsSinceEpoch}',
          userId: userId,
          record: record,
        ),
      );
    } catch (e) {
      debugPrint('[History] could not queue session: $e');
      return;
    }
    await syncPending();
  }

  @override
  Future<void> syncPending() async {
    if (_syncing) return;
    _syncing = true;
    try {
      final client = await _clientProvider.client();
      final currentUserId = client.auth.currentUser?.id;
      if (currentUserId == null) return;

      for (final session in await _store.load()) {
        if (session.userId != currentUserId) {
          // Sign-out already discards the outbox; this only guards against
          // uploading one account's sessions under another.
          await _store.remove(session.clientId);
          continue;
        }
        try {
          await client.from('personal_sessions').upsert(
            {
              'client_id': session.clientId,
              'user_id': session.userId,
              'started_at': session.record.startedAt.toUtc().toIso8601String(),
              'total_seconds': session.record.totalDuration.inSeconds,
              'focused_seconds': session.record.focusedDuration.inSeconds,
              'outcome': session.record.outcome.name,
              'violation_count': session.record.violationCount,
              'call_exemption_count': session.record.callExemptionCount,
            },
            onConflict: 'client_id',
            ignoreDuplicates: true,
          );
          await _store.remove(session.clientId);
        } on PostgrestException catch (e) {
          // The server rejected this record for a reason a retry won't fix.
          // Drop it so it can't block the sessions queued behind it.
          debugPrint('[History] server rejected a session, dropping it: ${e.message}');
          await _store.remove(session.clientId);
        } catch (e) {
          // Network or auth trouble. Stop here so order is kept; the rest
          // waits for the next sync trigger.
          debugPrint('[History] sync paused, will retry: $e');
          return;
        }
      }
    } catch (e) {
      debugPrint('[History] sync paused, will retry: $e');
    } finally {
      _syncing = false;
    }
  }

  @override
  Future<Result<List<SessionRecord>>> getAll() async {
    try {
      final client = await _clientProvider.client();
      final rows = await client
          .from('personal_sessions')
          .select()
          .order('started_at', ascending: true);
      return Result.success([for (final row in rows) _fromRow(row)]);
    } catch (e) {
      debugPrint('[History] could not load sessions: $e');
      return Result.failure(
        NetworkFailure('Could not load your session history: $e'),
      );
    }
  }

  SessionRecord _fromRow(Map<String, dynamic> row) {
    return SessionRecord(
      startedAt: DateTime.parse(row['started_at'] as String).toLocal(),
      totalDuration: Duration(seconds: row['total_seconds'] as int),
      focusedDuration: Duration(seconds: row['focused_seconds'] as int),
      outcome: row['outcome'] == 'completed'
          ? SessionOutcome.completed
          : SessionOutcome.cancelled,
      violationCount: row['violation_count'] as int,
      callExemptionCount: row['call_exemption_count'] as int,
    );
  }
}
