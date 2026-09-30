import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_motion.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../design/ambient_background.dart';
import '../../../../design/primary_action_button.dart';
import '../../domain/entities/focus_session_status.dart';
import '../cubit/focus_session_cubit.dart';
import '../cubit/focus_session_state.dart';
import '../widgets/active_focus_view.dart';
import '../widgets/completion_view.dart';
import '../widgets/end_session_button.dart';
import '../widgets/placement_view.dart';
import '../widgets/violation_view.dart';

/// The single route that hosts placement, active monitoring, and
/// completion (spec §16). Which view renders is driven entirely by
/// [FocusSessionCubit]'s state, not by separate routes — a session's
/// progress through its lifecycle is Cubit-owned, so letting the route
/// itself track a sub-step would risk the two desyncing (e.g. the Cubit
/// auto-advancing from placement to active without a matching navigation
/// call). One route, one source of truth.
///
/// [AmbientBackground] wraps the `AnimatedSwitcher`, not the individual
/// views — every inner view renders on a transparent `Scaffold` so the
/// same background image persists underneath every state.
///
/// [PopScope] guards the system back button while a session is actually
/// running (active/paused/interrupted/resuming — the same set
/// `HomePage`'s "Resume Session" check uses): without it, back would
/// silently end monitoring with zero confirmation, while the identical
/// action via the on-screen [EndSessionButton] always confirms first —
/// [confirmAndEndSession] is the same function either path calls, so
/// there's exactly one way this decision gets made. Placement
/// (waitingForPlacement/arming) is deliberately excluded — its own
/// "Cancel" button already exits without confirmation, nothing is armed
/// yet, so back should match that, not the running behavior.
class FocusSessionPage extends StatelessWidget {
  const FocusSessionPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FocusSessionCubit, FocusSessionState>(
      builder: (context, state) {
        // Keyed by view *group*, not status, so a same-screen status change
        // (waitingForPlacement <-> arming, active <-> paused, ...) rebuilds
        // in place rather than re-triggering the cross-fade — only an
        // actual screen change (placement -> active -> violation ->
        // completion) should animate.
        final (key, child) = switch (state.status) {
          FocusSessionStatus.waitingForPlacement || FocusSessionStatus.arming =>
            (const ValueKey('placement'), PlacementView(state: state)),
          FocusSessionStatus.active || FocusSessionStatus.paused => (
            const ValueKey('active'),
            ActiveFocusView(state: state),
          ),
          FocusSessionStatus.interrupted || FocusSessionStatus.resuming => (
            const ValueKey('violation'),
            ViolationView(state: state),
          ),
          FocusSessionStatus.completed || FocusSessionStatus.cancelled => (
            const ValueKey('completion'),
            CompletionView(state: state),
          ),
          // No session running — this route was opened directly rather
          // than via Session Setup. Send the user back rather than
          // rendering a blank/confusing screen.
          FocusSessionStatus.idle => (
            const ValueKey('idle'),
            const _NoActiveSession(),
          ),
        };

        final running =
            state.status == FocusSessionStatus.active ||
            state.status == FocusSessionStatus.paused ||
            state.status == FocusSessionStatus.interrupted ||
            state.status == FocusSessionStatus.resuming;

        // AnimatedSwitcher's default layout briefly stacks the outgoing and
        // incoming Scaffold on top of each other for the crossfade — safe
        // here because all five views are stateless projections of
        // [FocusSessionState] with no timers/observers of their own (the
        // countdown Timer lives on FocusSessionCubit, not the views), so a
        // momentary dual mount can't double any side effect. Transitions
        // are also infrequent (a handful of view-group changes per
        // session, never per-tick — see the key comment above), so the
        // extra frame of a second static screen is not a real cost.
        return AmbientBackground(
          child: PopScope(
            canPop: !running,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) confirmAndEndSession(context);
            },
            child: AnimatedSwitcher(
              duration: AppMotion.medium,
              switchInCurve: AppMotion.mediumCurve,
              switchOutCurve: AppMotion.mediumCurve,
              child: KeyedSubtree(key: key, child: child),
            ),
          ),
        );
      },
    );
  }
}

class _NoActiveSession extends StatelessWidget {
  const _NoActiveSession();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Focus Session')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'No focus session is running.',
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: palette.onSurfaceMuted),
              ),
              const SizedBox(height: 24),
              PrimaryActionButton(
                label: 'Back to Home',
                onPressed: () => context.goNamed(AppRoutes.homeName),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
