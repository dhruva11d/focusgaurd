import '../entities/session_record.dart';

/// Total focused time across all records whose [SessionRecord.startedAt]
/// falls on the same calendar day as [day] (spec §16's Home screen:
/// "today's focus time").
///
/// Pure — takes [day] as a parameter rather than reading a clock, so it's
/// deterministically testable (same discipline as the rest of this
/// project's domain layer: `PhysicalStateDetector` takes sensor
/// timestamps, `FocusTimer.tick` takes elapsed duration, this takes "what
/// day is it").
Duration totalFocusedDurationOn(List<SessionRecord> records, DateTime day) {
  var total = Duration.zero;
  for (final record in records) {
    final startedAt = record.startedAt;
    if (startedAt.year == day.year &&
        startedAt.month == day.month &&
        startedAt.day == day.day) {
      total += record.focusedDuration;
    }
  }
  return total;
}
