import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injector.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../design/ambient_background.dart';
import '../../../../design/fade_slide_in.dart';
import '../../../../design/hairline.dart';
import '../../../../design/hero_card.dart';
import '../../../../design/primary_action_button.dart';
import '../../../../design/section_label.dart';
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
///
/// Cardless (spec Part 4/15), matching `FocusSessionPage`'s "Liquid
/// Glass" direction: [AmbientBackground] behind everything, hierarchy
/// from typography/spacing/[Hairline] rather than boxed cards, and
/// [PrimaryActionButton] for the one tactile action on screen.
class HomePage extends StatelessWidget {
  const HomePage({super.key, this.onViewAllHistory});

  /// Switches [MainShell] to its History tab instead of navigating to a
  /// second, separate route for the same screen — without this, "View
  /// all" and the shell's own History tab would be two different paths
  /// to the same content, and the pushed one would leave History
  /// reachable by system back-button from a place the tab-bar didn't
  /// expect. `null` (this screen used standalone, outside the shell —
  /// still valid, every constructor default still resolves) falls back
  /// to pushing the real route instead.
  final VoidCallback? onViewAllHistory;

  @override
  Widget build(BuildContext context) {
    return AmbientBackground(
      child: BlocProvider<SessionHistoryCubit>(
        create: (_) => sl<SessionHistoryCubit>(),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: Text(
              'FocusGuard',
              style: AppTypography.appName(context.palette.onSurface),
            ),
          ),
          body: SafeArea(
            // Bottom padding clears MainShell's floating pill nav — this
            // screen has no idea the shell exists (still a perfectly
            // valid standalone route on its own), so it can't size around
            // a sibling; a fixed clearance is the simplest thing that
            // works for both contexts.
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.xl,
                AppSpacing.xl,
                88,
              ),
              // Doc §25.3–5 ("Personal Home"): the primary focus action
              // should visually dominate and be reached "almost
              // immediately" — greeting/context, then the action, then
              // recent activity as supporting content below it. Recent
              // sessions used to sit above the button, at the bottom of
              // the screen; that buries the one thing this screen exists
              // to offer under a list.
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FadeSlideIn(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _TodayFocusStat(),
                        const SizedBox(height: AppSpacing.xl),
                        const _StartOrResumeButton(),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const SectionLabel('Recent sessions'),
                      TextButton(
                        onPressed:
                            onViewAllHistory ??
                            () => context.pushNamed(AppRoutes.historyName),
                        child: const Text('View all'),
                      ),
                    ],
                  ),
                  const Expanded(child: _RecentSessionsList()),
                ],
              ),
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

    return PrimaryActionButton(
      label: running ? 'Resume Session' : 'Start Focus Session',
      icon: running ? Icons.arrow_forward_rounded : Icons.play_arrow_rounded,
      onPressed: () {
        HapticFeedback.lightImpact();
        if (running) {
          // Rejoining a session already in progress — `go`, not `push`:
          // system back should exit the app from here, the same
          // deliberate "no accidental exit from active monitoring"
          // choice `SessionSetupPage`'s own `go(sessionName)` makes once
          // a session actually starts.
          context.goNamed(AppRoutes.sessionName);
        } else {
          // A genuine sub-flow the user can cancel out of — `push` so
          // system back returns to Home instead of exiting the app.
          context.pushNamed(AppRoutes.sessionSetupName);
        }
      },
    );
  }
}

class _TodayFocusStat extends StatelessWidget {
  const _TodayFocusStat();

  @override
  Widget build(BuildContext context) {
    final todayFocused = context
        .watch<SessionHistoryCubit>()
        .state
        .todayFocusedDuration;

    final palette = context.palette;

    // The exact same dark, smoky-navy HeroCard treatment `CurveChartCard`
    // uses (including its teal pooling-light glow) — one consistent
    // "hero card" look across Home and Session History, no green tint.
    return HeroCard(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: -AppSpacing.xl,
            right: -AppSpacing.xl,
            bottom: -AppSpacing.xl - 20,
            height: 160,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [
                      AppColors.mistySkyLight.withValues(alpha: 0.55),
                      AppColors.mistySkyLight.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Today',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: palette.heroOnSurface,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                formatMinutes(todayFocused),
                style: AppTypography.heroStat(palette.heroOnSurface),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'focused',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: palette.heroOnSurfaceMuted,
                ),
              ),
            ],
          ),
        ],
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
      return const SizedBox.shrink();
    }
    if (state.status == SessionHistoryStatus.failed) {
      return Center(
        child: Text(
          "Couldn't load recent sessions",
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: context.palette.onSurfaceMuted,
          ),
        ),
      );
    }
    if (state.records.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          // The doodle is sized to match the other empty-state
          // illustrations (session history, waiting room) rather than
          // squeezed to fit this Expanded's share of the screen — on a
          // short viewport this scrolls instead of overflowing.
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/images/two empty chairs.png',
                height: 120,
                fit: BoxFit.contain,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'No sessions yet',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: context.palette.onSurfaceMuted,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final mostRecentFirst = state.records.reversed.take(_maxShown).toList();
    return ListView(
      children: [
        for (final record in mostRecentFirst) ...[
          SessionRecordTile(record: record),
          const Hairline(),
        ],
      ],
    );
  }
}
