import '../../../../core/error/result.dart';
import '../entities/session_record.dart';

/// Persistence of past focus sessions: the server, plus a device outbox for
/// sessions finished while offline (see `syncPending`).
abstract class SessionHistoryRepository {
  Future<void> record(SessionRecord record);

  /// Oldest first. Callers that want "most recent" reverse it themselves —
  /// keeping this repository's ordering fixed and simple rather than
  /// taking a sort-direction parameter nothing currently varies.
  ///
  /// A failure means the server couldn't be reached or refused the read.
  /// It must not be reported as an empty history, because the user would
  /// think their sessions were lost.
  Future<Result<List<SessionRecord>>> getAll();

  /// Uploads any sessions finished while offline. Safe to call often — a
  /// call that finds nothing to do, or finds a sync already running, returns
  /// immediately.
  Future<void> syncPending();
}
