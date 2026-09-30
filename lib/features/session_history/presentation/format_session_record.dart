/// Shared formatting helpers for displaying [SessionRecord]s — used by both
/// `HomePage`'s recent-sessions preview and the full `SessionHistoryPage`,
/// so the two screens can't drift into inconsistent date/duration wording.
library;

String formatMinutes(Duration duration) {
  final totalMinutes = duration.inMinutes;
  if (totalMinutes < 60) return '${totalMinutes}m';
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  return minutes == 0 ? '${hours}h' : '${hours}h ${minutes}m';
}

String formatSessionDate(DateTime dateTime) {
  final now = DateTime.now();
  final isToday =
      dateTime.year == now.year &&
      dateTime.month == now.month &&
      dateTime.day == now.day;
  final hour = dateTime.hour % 12 == 0 ? 12 : dateTime.hour % 12;
  final minute = dateTime.minute.toString().padLeft(2, '0');
  final period = dateTime.hour < 12 ? 'AM' : 'PM';
  final time = '$hour:$minute $period';
  if (isToday) return 'Today, $time';

  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[dateTime.month - 1]} ${dateTime.day}, $time';
}

const _monthAbbreviations = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// "Jun 8 – Jun 14" for the 7-day week starting on [weekStart].
String formatWeekRange(DateTime weekStart) {
  final end = DateTime(weekStart.year, weekStart.month, weekStart.day + 6);
  String part(DateTime d) => '${_monthAbbreviations[d.month - 1]} ${d.day}';
  return '${part(weekStart)} – ${part(end)}';
}
