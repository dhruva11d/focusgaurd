import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injector.dart';
import '../../../../app/router/app_routes.dart';
import '../../../focus_session/domain/entities/focus_session_status.dart';
import '../../../focus_session/presentation/cubit/focus_session_cubit.dart';
import '../../../session_history/presentation/cubit/session_history_cubit.dart';
import '../../../session_history/presentation/cubit/session_history_state.dart';
import '../../../session_history/presentation/format_session_record.dart';
import '../../../session_history/presentation/widgets/session_record_tile.dart';

/// The app's landing screen.
///
/// Today's focus time and recent sessions are now real, persisted data
/// (Phase 9) — [SessionHistoryCubit] loads it fresh each time this screen
/// is built (it's screen-scoped, so navigating here after a session ends
/// naturally reloads). The "Start Focus Session" action reflects
/// [FocusSessionCubit]'s current status, becoming "Resume Session" rather
/// than offering to start a second session on top of one already running.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SessionHistoryCubit>(
      create: (_) => sl<SessionHistoryCubit>(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('FocusGuard'),
          actions: [
            IconButton(
              icon: const Icon(Icons.settings_outlined),
              tooltip: 'Settings',
              onPressed: () => context.goNamed(AppRoutes.settingsName),
            ),
          ],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _TodayFocusCard(),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Recent sessions', style: Theme.of(context).textTheme.titleMedium),
                    TextButton(
                      onPressed: () => context.goNamed(AppRoutes.historyName),
                      child: const Text('View all'),
                    ),
                  ],
                ),
                const Expanded(child: _RecentSessionsList()),
                const _StartOrResumeButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StartOrResumeButton extends StatelessWidget {
  const _StartOrResumeButton();

  @override
  Widget build(BuildContext context) {
    final status = context.watch<FocusSessionCubit>().state.status;
    final running =
        status != FocusSessionStatus.idle &&
        status != FocusSessionStatus.completed &&
        status != FocusSessionStatus.cancelled;

    return FilledButton.icon(
      onPressed: () {
        HapticFeedback.lightImpact();
        context.goNamed(running ? AppRoutes.sessionName : AppRoutes.sessionSetupName);
      },
      icon: Icon(running ? Icons.arrow_forward : Icons.play_arrow_rounded),
      label: Text(running ? 'Resume Session' : 'Start Focus Session'),
    );
  }
}

class _TodayFocusCard extends StatelessWidget {
  const _TodayFocusCard();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final todayFocused = context.watch<SessionHistoryCubit>().state.todayFocusedDuration;

    return Card(
      color: scheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Icon(Icons.timer_outlined, color: scheme.onPrimaryContainer, size: 32),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Today',
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: scheme.onPrimaryContainer),
                ),
                Text(
                  '${formatMinutes(todayFocused)} focused',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: scheme.onPrimaryContainer,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentSessionsList extends StatelessWidget {
  const _RecentSessionsList();

  static const _maxShown = 5;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<SessionHistoryCubit>().state;
    if (state.status == SessionHistoryStatus.loading) {
      return const Center(child: CircularProgressIndicator());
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

    final mostRecentFirst = state.records.reversed.take(_maxShown).toList();
    return ListView.separated(
      itemCount: mostRecentFirst.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) => SessionRecordTile(record: mostRecentFirst[index]),
    );
  }
}
