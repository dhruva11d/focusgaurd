import 'package:flutter/material.dart';

import '../../domain/entities/session_outcome.dart';
import '../../domain/entities/session_record.dart';
import '../format_session_record.dart';

/// A single past session, rendered the same way wherever session history
/// appears — `HomePage`'s recent-sessions preview and the full
/// `SessionHistoryPage` list.
class SessionRecordTile extends StatelessWidget {
  const SessionRecordTile({super.key, required this.record});

  final SessionRecord record;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final completed = record.outcome == SessionOutcome.completed;

    return Card(
      child: ListTile(
        leading: Icon(
          completed ? Icons.check_circle_outline : Icons.stop_circle_outlined,
          color: completed ? scheme.primary : scheme.outline,
        ),
        title: Text('${formatMinutes(record.focusedDuration)} focused'),
        subtitle: Text(formatSessionDate(record.startedAt)),
        trailing: record.violationCount > 0
            ? Text(
                '${record.violationCount} ${record.violationCount == 1 ? 'violation' : 'violations'}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.error),
              )
            : null,
      ),
    );
  }
}
