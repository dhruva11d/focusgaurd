import 'package:flutter/foundation.dart';

import '../../../community/data/supabase_client_provider.dart';
import '../../domain/entities/session_outcome.dart';
import '../../domain/entities/session_record.dart';
import '../../domain/repositories/session_history_repository.dart';

/// Personal session history, stored on the server per account. Only ever
/// reads and writes the signed-in user's own rows (RLS enforces it).
///
/// A failed write is logged, not retried — a session that couldn't be saved
/// while offline is lost. Offline queuing is a known gap, not handled here.
class SupabaseSessionHistoryRepository implements SessionHistoryRepository {
  SupabaseSessionHistoryRepository(this._clientProvider);

  final SupabaseClientProvider _clientProvider;

  @override
  Future<void> record(SessionRecord record) async {
    try {
      final client = await _clientProvider.client();
      final userId = client.auth.currentUser?.id;
      if (userId == null) {
        debugPrint('[History] no signed-in account; session not saved');
        return;
      }
      await client.from('personal_sessions').insert({
        'user_id': userId,
        'started_at': record.startedAt.toUtc().toIso8601String(),
        'total_seconds': record.totalDuration.inSeconds,
        'focused_seconds': record.focusedDuration.inSeconds,
        'outcome': record.outcome.name,
        'violation_count': record.violationCount,
        'call_exemption_count': record.callExemptionCount,
      });
    } catch (e) {
      debugPrint('[History] could not save session: $e');
    }
  }

  @override
  Future<List<SessionRecord>> getAll() async {
    try {
      final client = await _clientProvider.client();
      final rows = await client
          .from('personal_sessions')
          .select()
          .order('started_at', ascending: true);
      return [for (final row in rows) _fromRow(row)];
    } catch (e) {
      debugPrint('[History] could not load sessions: $e');
      return const [];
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
