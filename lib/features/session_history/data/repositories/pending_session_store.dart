import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/session_outcome.dart';
import '../../domain/entities/session_record.dart';

const _storageKey = 'session_history.pending.v1';

/// Sessions finished while offline, waiting to upload. Oldest first.
const maxPendingSessions = 500;

/// A finished session that hasn't reached the server yet.
class PendingSession {
  const PendingSession({
    required this.clientId,
    required this.userId,
    required this.record,
  });

  /// Unique per user and per session, so a retried upload is idempotent.
  final String clientId;
  final String userId;
  final SessionRecord record;
}

/// Device-local outbox for finished sessions. Stored as one JSON list.
///
/// Every operation is a read-modify-write of that whole list, so operations
/// run one at a time through [_serialized]. Otherwise an add and a remove
/// that overlap could each read the same list and the later write would
/// silently drop the other's change.
class PendingSessionStore {
  Future<void> _queue = Future.value();

  Future<List<PendingSession>> load() => _serialized(_readAll);

  /// Appends [session], dropping the oldest entries once the cap is hit.
  Future<void> add(PendingSession session) => _serialized(() async {
    final current = await _readAll();
    final updated = [...current, session];
    final capped = updated.length > maxPendingSessions
        ? updated.sublist(updated.length - maxPendingSessions)
        : updated;
    await _writeAll(capped);
  });

  Future<void> remove(String clientId) => _serialized(() async {
    final current = await _readAll();
    await _writeAll([
      for (final s in current)
        if (s.clientId != clientId) s,
    ]);
  });

  Future<void> clear() => _serialized(() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
  });

  Future<T> _serialized<T>(Future<T> Function() action) {
    final run = _queue.then((_) => action());
    // Later operations wait for this one whether it succeeded or failed.
    _queue = run.then<void>((_) {}, onError: (_) {});
    return run;
  }

  Future<List<PendingSession>> _readAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null) return const [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return [for (final entry in decoded) _decode(entry as Map<String, dynamic>)];
    } catch (e) {
      // A corrupt outbox must not block the app; dropping it loses only
      // sessions that never reached the server.
      debugPrint('[History] discarding unreadable pending sessions: $e');
      return const [];
    }
  }

  Future<void> _writeAll(List<PendingSession> sessions) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(sessions.map(_encode).toList()),
    );
  }

  Map<String, dynamic> _encode(PendingSession s) => {
    'client_id': s.clientId,
    'user_id': s.userId,
    'started_at': s.record.startedAt.toUtc().toIso8601String(),
    'total_seconds': s.record.totalDuration.inSeconds,
    'focused_seconds': s.record.focusedDuration.inSeconds,
    'outcome': s.record.outcome.name,
    'violation_count': s.record.violationCount,
    'call_exemption_count': s.record.callExemptionCount,
  };

  PendingSession _decode(Map<String, dynamic> m) => PendingSession(
    clientId: m['client_id'] as String,
    userId: m['user_id'] as String,
    record: SessionRecord(
      startedAt: DateTime.parse(m['started_at'] as String).toLocal(),
      totalDuration: Duration(seconds: m['total_seconds'] as int),
      focusedDuration: Duration(seconds: m['focused_seconds'] as int),
      outcome: m['outcome'] == 'completed'
          ? SessionOutcome.completed
          : SessionOutcome.cancelled,
      violationCount: m['violation_count'] as int,
      callExemptionCount: m['call_exemption_count'] as int,
    ),
  );
}
