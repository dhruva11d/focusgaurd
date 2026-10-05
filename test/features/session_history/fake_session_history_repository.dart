import 'package:untitled5/features/session_history/domain/entities/session_record.dart';
import 'package:untitled5/features/session_history/domain/repositories/session_history_repository.dart';

/// Test double for [SessionHistoryRepository], backed by a plain
/// in-memory list rather than real storage.
class FakeSessionHistoryRepository implements SessionHistoryRepository {
  final List<SessionRecord> stored = [];
  Object? errorToThrowOnGetAll;

  @override
  Future<void> record(SessionRecord record) async => stored.add(record);

  @override
  Future<List<SessionRecord>> getAll() async {
    final error = errorToThrowOnGetAll;
    if (error != null) throw error;
    return List.unmodifiable(stored);
  }

  @override
  Future<void> syncPending() async {}
}
