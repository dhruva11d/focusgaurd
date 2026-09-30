import '../entities/session_record.dart';

/// The Sunday at 00:00 (local) that starts the week containing [day] —
/// the S M T W T F S order the week chart lays its days out in.
DateTime startOfWeek(DateTime day) {
  final midnight = DateTime(day.year, day.month, day.day);
  // DateTime.weekday: Monday = 1 … Sunday = 7.
  return DateTime(
    midnight.year,
    midnight.month,
    midnight.day - (midnight.weekday % 7),
  );
}

/// One week's worth of focus history, starting on [weekStart] (a Sunday,
/// as returned by [startOfWeek]).
class WeeklyFocusSummary {
  const WeeklyFocusSummary({
    required this.weekStart,
    required this.dailyFocused,
    required this.sessionCount,
    required this.violationCount,
  });

  final DateTime weekStart;

  /// Focused time for each of the 7 days, Sunday first.
  final List<Duration> dailyFocused;
  final int sessionCount;
  final int violationCount;

  Duration get totalFocused =>
      dailyFocused.fold(Duration.zero, (sum, d) => sum + d);

  Duration get averageSessionLength =>
      sessionCount == 0 ? Duration.zero : totalFocused ~/ sessionCount;
}

/// Pure (takes [weekStart] rather than reading a clock), like
/// `totalFocusedDurationOn`.
WeeklyFocusSummary summarizeWeek(
  List<SessionRecord> records,
  DateTime weekStart,
) {
  final daily = List<Duration>.filled(7, Duration.zero);
  var sessions = 0;
  var violations = 0;
  for (final record in records) {
    final started = record.startedAt;
    // Calendar-day difference via UTC so a 23/25h DST day can't shift the
    // index (`inDays` truncates).
    final index = DateTime.utc(started.year, started.month, started.day)
        .difference(
          DateTime.utc(weekStart.year, weekStart.month, weekStart.day),
        )
        .inDays;
    if (index < 0 || index > 6) continue;
    daily[index] += record.focusedDuration;
    sessions++;
    violations += record.violationCount;
  }
  return WeeklyFocusSummary(
    weekStart: weekStart,
    dailyFocused: daily,
    sessionCount: sessions,
    violationCount: violations,
  );
}

/// Whole-percent change from [previous] to [current], or null when there's
/// no previous value to compare against.
int? percentChange(num current, num previous) {
  if (previous == 0) return null;
  return ((current - previous) / previous * 100).round();
}
