import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../domain/entities/session_outcome.dart';
import '../../domain/entities/session_record.dart';
import '../format_session_record.dart';

/// A single past session, rendered the same way wherever session history
/// appears — `HomePage`'s recent-sessions preview and the full
/// `SessionHistoryPage` list.
///
/// Cardless (spec Part 4/15): an icon plus two lines of type, not a
/// `Card`/`ListTile` box — the caller separates rows with a `Hairline`
/// rather than this widget boxing itself.
class SessionRecordTile extends StatelessWidget {
  const SessionRecordTile({super.key, required this.record});

  final SessionRecord record;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final completed = record.outcome == SessionOutcome.completed;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Icon(
            completed ? Icons.check_circle_outline : Icons.stop_circle_outlined,
            color: completed ? palette.secure : palette.onSurfaceFaint,
            size: 22,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${formatMinutes(record.focusedDuration)} focused',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                Text(
                  formatSessionDate(record.startedAt),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          if (record.violationCount > 0)
            Text(
              '${record.violationCount} ${record.violationCount == 1 ? 'violation' : 'violations'}',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: palette.violation),
            ),
        ],
      ),
    );
  }
}
