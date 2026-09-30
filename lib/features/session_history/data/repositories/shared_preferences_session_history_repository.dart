import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/session_outcome.dart';
import '../../domain/entities/session_record.dart';
import '../../domain/repositories/session_history_repository.dart';
import '../config/session_history_config.dart';

const _storageKey = 'session_history.records';

/// [SessionHistoryRepository] backed by `shared_preferences`, storing the
/// whole record list as one JSON-encoded string.
///
/// No injectable seam here (unlike this project's platform-channel-backed
/// repositories) — `shared_preferences` ships its own official test
/// double, `SharedPreferences.setMockInitialValues()`, which is the
/// intended way to test code built on it; adding a second injection
/// mechanism on top would just duplicate what the package already
/// provides.
///
/// Decoding is defensive: a single malformed stored entry (a future
/// schema change, a partially-written value) is skipped rather than
/// discarding the whole history or throwing — the practical, simpler
/// analog of `evie`'s versioned-migration discipline at this storage
/// tier's scale (one JSON blob, not a relational schema).
class SharedPreferencesSessionHistoryRepository
    implements SessionHistoryRepository {
  @override
  Future<void> record(SessionRecord record) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = await getAll();
    final updated = [...existing, record];
    final trimmed = updated.length > SessionHistoryConfig.maxStoredRecords
        ? updated.sublist(
            updated.length - SessionHistoryConfig.maxStoredRecords,
          )
        : updated;
    await prefs.setString(
      _storageKey,
      jsonEncode(trimmed.map(_encode).toList()),
    );
  }

  @override
  Future<List<SessionRecord>> getAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null) return const [];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final entry in decoded)
          if (_tryDecode(entry) case final record?) record,
      ];
    } catch (_) {
      return const [];
    }
  }

  Map<String, dynamic> _encode(SessionRecord record) => {
    'startedAt': record.startedAt.toIso8601String(),
    'totalDurationMs': record.totalDuration.inMilliseconds,
    'focusedDurationMs': record.focusedDuration.inMilliseconds,
    'outcome': record.outcome.name,
    'violationCount': record.violationCount,
    'callExemptionCount': record.callExemptionCount,
  };

  SessionRecord? _tryDecode(dynamic entry) {
    try {
      if (entry is! Map) return null;
      return SessionRecord(
        startedAt: DateTime.parse(entry['startedAt'] as String),
        totalDuration: Duration(milliseconds: entry['totalDurationMs'] as int),
        focusedDuration: Duration(
          milliseconds: entry['focusedDurationMs'] as int,
        ),
        outcome: SessionOutcome.values.byName(entry['outcome'] as String),
        violationCount: entry['violationCount'] as int,
        callExemptionCount: entry['callExemptionCount'] as int,
      );
    } catch (_) {
      return null;
    }
  }
}
