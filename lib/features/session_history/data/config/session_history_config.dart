/// Centralized, explainable persistence limits.
abstract final class SessionHistoryConfig {
  /// Safety cap on stored records. SharedPreferences is meant for small
  /// structured data, not an unbounded, ever-growing log — a focus app
  /// used daily for months could otherwise accumulate thousands of
  /// entries. Oldest records are dropped once this is exceeded.
  static const int maxStoredRecords = 500;
}
