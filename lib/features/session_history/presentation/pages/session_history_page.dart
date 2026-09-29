import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/di/injector.dart';
import '../../domain/entities/session_history_stats.dart';
import '../cubit/session_history_cubit.dart';
import '../cubit/session_history_state.dart';
import '../format_session_record.dart';
import '../widgets/session_record_tile.dart';

/// The full session history (spec §26) — every recorded session plus the
/// all-time [SessionHistoryStats] summary. `HomePage` only shows the 5 most
/// recent sessions and today's total; this screen is where "View all" leads.
///
/// Screen-scoped like `HomePage`'s: it creates its own
/// [SessionHistoryCubit] and reloads from persistence each time it's
/// opened, rather than reusing a shared instance, so it always reflects
/// whatever session most recently finished.
class SessionHistoryPage extends StatelessWidget {
  const SessionHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SessionHistoryCubit>(
      create: (_) => sl<SessionHistoryCubit>(),
      child: Scaffold(
        appBar: AppBar(title: const Text('Session History')),
        body: SafeArea(
          child: BlocBuilder<SessionHistoryCubit, SessionHistoryState>(
            builder: (context, state) {
              if (state.status == SessionHistoryStatus.loading) {
                return const SizedBox.shrink();
              }
              if (state.records.isEmpty) {
                return Center(
                  child: Text(
                    'No sessions yet',
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.outline),
                  ),
                );
              }

              final mostRecentFirst = state.records.reversed.toList();
              return ListView.separated(
                padding: const EdgeInsets.all(20),
                itemCount: mostRecentFirst.length + 1,
                separatorBuilder: (_, index) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _StatsSummary(stats: state.stats),
                    );
                  }
                  return SessionRecordTile(record: mostRecentFirst[index - 1]);
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _StatsSummary extends StatelessWidget {
  const _StatsSummary({required this.stats});

  final SessionHistoryStats stats;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Card(
      color: scheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('All time', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            Wrap(
              spacing: 24,
              runSpacing: 12,
              children: [
                _Stat(label: 'Total focus time', value: formatMinutes(stats.totalFocusedDuration)),
                _Stat(label: 'Sessions', value: '${stats.totalSessions}'),
                _Stat(label: 'Completed', value: '${stats.completedSessions}'),
                _Stat(label: 'Interrupted', value: '${stats.interruptedSessions}'),
                _Stat(label: 'Average length', value: formatMinutes(stats.averageSessionLength)),
                _Stat(label: 'Longest uninterrupted', value: formatMinutes(stats.longestUninterruptedSession)),
                _Stat(label: 'Violations', value: '${stats.totalViolations}'),
                _Stat(label: 'Call exemptions', value: '${stats.totalCallExemptions}'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 140,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.outline),
          ),
        ],
      ),
    );
  }
}
