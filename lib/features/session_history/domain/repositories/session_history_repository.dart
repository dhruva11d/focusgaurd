import '../entities/session_record.dart';

/// Local-only persistence of past focus sessions (spec §25: "the first
/// production version should work offline"; no backend, no sync).
abstract class SessionHistoryRepository {
  Future<void> record(SessionRecord record);

  /// Oldest first. Callers that want "most recent" reverse it themselves —
  /// keeping this repository's ordering fixed and simple rather than
  /// taking a sort-direction parameter nothing currently varies.
  Future<List<SessionRecord>> getAll();

  /// Uploads any sessions finished while offline. Safe to call often — a
  /// call that finds nothing to do, or finds a sync already running, returns
  /// immediately.
  Future<void> syncPending();
}
