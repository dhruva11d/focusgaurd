import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injector.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../design/ambient_background.dart';
import '../../../../design/fade_slide_in.dart';
import '../../../../design/hairline.dart';
import '../../../../design/curve_chart_card.dart';
import '../../../../design/primary_action_button.dart';
import '../../../../design/section_label.dart';
import '../../../../design/stat_pill.dart';
import '../../../../app/theme/app_gradients.dart';
import '../../domain/entities/session_history_stats.dart';
import '../../domain/entities/session_record.dart';
import '../../domain/services/weekly_focus_summary.dart';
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
    return AmbientBackground(
      child: BlocProvider<SessionHistoryCubit>(
        create: (_) => sl<SessionHistoryCubit>(),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(title: const Text('Session History')),
          body: SafeArea(
            child: BlocBuilder<SessionHistoryCubit, SessionHistoryState>(
              builder: (context, state) {
                if (state.status == SessionHistoryStatus.loading) {
                  return const SizedBox.shrink();
                }
                if (state.status == SessionHistoryStatus.failed) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            "Couldn't load your session history.",
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Check your connection and try again.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          PrimaryActionButton(
                            label: 'Try again',
                            onPressed: () =>
                                context.read<SessionHistoryCubit>().load(),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                if (state.records.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(
                            'assets/images/empty calender.png',
                            height: 200,
                            fit: BoxFit.contain,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'No focus sessions yet.',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Start your first session to build your history.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          PrimaryActionButton(
                            label: 'Start Focus',
                            onPressed: () =>
                                context.pushNamed(AppRoutes.sessionSetupName),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final mostRecentFirst = state.records.reversed.toList();
                return ListView(
                  // Bottom clearance for MainShell's floating pill nav —
                  // see HomePage's identical padding for why this is a
                  // fixed value rather than shell-aware sizing.
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.xl,
                    AppSpacing.xl,
                    88,
                  ),
                  children: [
                    FadeSlideIn(child: _WeekSection(records: state.records)),
                    const SizedBox(height: AppSpacing.xl),
                    _StatsSummary(stats: state.stats),
                    const SizedBox(height: AppSpacing.xl),
                    const SectionLabel('Recent sessions'),
                    const SizedBox(height: AppSpacing.sm),
                    for (final record in mostRecentFirst) ...[
                      SessionRecordTile(record: record),
                      const Hairline(),
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// The reference stats screen's composition: the weekly curve card with
/// its day selector, then a 2×2 grid of vivid metric pills (this week's
/// sessions, average length, violations, and a "+" shortcut to start a
/// session). Owns only transient view state — which week and day are
/// showing — everything it displays is derived from [records].
class _WeekSection extends StatefulWidget {
  const _WeekSection({required this.records});

  final List<SessionRecord> records;

  @override
  State<_WeekSection> createState() => _WeekSectionState();
}

class _WeekSectionState extends State<_WeekSection> {
  late final DateTime _currentWeekStart = startOfWeek(DateTime.now());
  int _weekOffset = 0;
  int _selectedDay = DateTime.now().weekday % 7;

  DateTime _weekStartFor(int offset) => DateTime(
    _currentWeekStart.year,
    _currentWeekStart.month,
    _currentWeekStart.day + offset * 7,
  );

  void _changeWeek(int delta) {
    setState(() {
      _weekOffset += delta;
      // Landing back on this week snaps to today; other weeks keep the
      // chosen weekday so flipping through weeks compares like with like.
      if (_weekOffset == 0) _selectedDay = DateTime.now().weekday % 7;
    });
  }

  @override
  Widget build(BuildContext context) {
    final weekStart = _weekStartFor(_weekOffset);
    final week = summarizeWeek(widget.records, weekStart);
    final previous = summarizeWeek(
      widget.records,
      _weekStartFor(_weekOffset - 1),
    );
    final earliestStart = widget.records
        .map((r) => r.startedAt)
        .reduce((a, b) => a.isBefore(b) ? a : b);
    final earliestWeek = startOfWeek(earliestStart);
    final canGoBack = weekStart.isAfter(earliestWeek);

    return Column(
      children: [
        CurveChartCard(
          title: 'Focus per day',
          selectedValueLabel: formatMinutes(week.dailyFocused[_selectedDay]),
          values: [for (final d in week.dailyFocused) d.inSeconds.toDouble()],
          selectedIndex: _selectedDay,
          onDaySelected: (i) => setState(() => _selectedDay = i),
          rangeLabel: formatWeekRange(weekStart),
          onPreviousWeek: canGoBack ? () => _changeWeek(-1) : null,
          onNextWeek: _weekOffset < 0 ? () => _changeWeek(1) : null,
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: StatPill(
                label: 'Sessions',
                value: '${week.sessionCount}',
                gradientColors: AppGradients.pillMagenta,
                changePercent: percentChange(
                  week.sessionCount,
                  previous.sessionCount,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: StatPill(
                label: 'Average length',
                value: '${week.averageSessionLength.inMinutes}',
                unit: 'min',
                gradientColors: AppGradients.pillIndigo,
                changePercent: percentChange(
                  week.averageSessionLength.inSeconds,
                  previous.averageSessionLength.inSeconds,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: StatPill(
                label: 'Violations',
                value: '${week.violationCount}',
                gradientColors: AppGradients.pillSunset,
                changePercent: percentChange(
                  week.violationCount,
                  previous.violationCount,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: AddPill(
                semanticLabel: 'Start a focus session',
                onTap: () => context.pushNamed(AppRoutes.sessionSetupName),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatsSummary extends StatelessWidget {
  const _StatsSummary({required this.stats});

  final SessionHistoryStats stats;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('All time'),
        const SizedBox(height: AppSpacing.md),
        // One hero number, not eight equally-loud cards: total focus
        // time is the number this screen exists to answer, so it's the
        // single thing that gets the dark hero treatment. Everything
        // else is secondary detail — a quiet, muted list below it.
        // One hero number, not eight equally-loud cards: total focus
        // time is the number this screen exists to answer. The screen's
        // single dark card is the weekly chart above, so this is plain
        // large type; everything else is a quiet, muted list below it.
        Text(
          formatMinutes(stats.totalFocusedDuration),
          style: AppTypography.heroStat(palette.onSurface),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Total focus time',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: palette.onSurfaceMuted),
        ),
        const SizedBox(height: AppSpacing.lg),
        _StatRow(label: 'Sessions', value: '${stats.totalSessions}'),
        const Hairline(),
        _StatRow(label: 'Completed', value: '${stats.completedSessions}'),
        const Hairline(),
        _StatRow(
          label: 'Interrupted',
          value: '${stats.interruptedSessions}',
          emphasize: stats.interruptedSessions > 0,
        ),
        const Hairline(),
        _StatRow(
          label: 'Average length',
          value: formatMinutes(stats.averageSessionLength),
        ),
        const Hairline(),
        _StatRow(
          label: 'Longest uninterrupted',
          value: formatMinutes(stats.longestUninterruptedSession),
        ),
        const Hairline(),
        _StatRow(
          label: 'Violations',
          value: '${stats.totalViolations}',
          emphasize: stats.totalViolations > 0,
        ),
        const Hairline(),
        _StatRow(
          label: 'Call exemptions',
          value: '${stats.totalCallExemptions}',
        ),
      ],
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: palette.onSurfaceMuted),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: emphasize ? palette.violation : palette.onSurface,
              fontWeight: emphasize ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
