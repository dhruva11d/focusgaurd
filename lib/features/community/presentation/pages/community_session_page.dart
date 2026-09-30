import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injector.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/error/user_facing_message.dart';
import '../../../../design/ambient_background.dart';
import '../../../../design/fade_slide_in.dart';
import '../../../../design/glass_dialog.dart';
import '../../../../design/hairline.dart';
import '../../../../design/hero_card.dart';
import '../../../../design/section_label.dart';
import '../../../../design/secondary_action_button.dart';
import '../../../focus_session/presentation/widgets/focus_session_formatting.dart';
import '../../domain/entities/community_monitor_status.dart';
import '../../domain/entities/participant_session_state.dart';
import '../../domain/entities/participant_status.dart';
import '../../domain/repositories/community_session_repository.dart';
import '../community_session_args.dart';
import '../cubit/community_focus_monitor_cubit.dart';
import '../cubit/community_focus_monitor_state.dart';
import '../participant_status_label.dart';
import '../cubit/participant_state_publisher.dart';

/// The shared countdown (spec Part 18, Phase 6) plus, as of Phase 7, this
/// device's own local placement/violation monitoring — the "connect the
/// existing Focus Engine" step. [formatDuration]/[phoneStateLabel] are the
/// exact same shared helpers Personal Mode's Active Focus screen uses, not
/// reimplemented here.
///
/// Still shows nothing about *other* participants (spec Part 18: "The
/// participant should remain focused," not see a dashboard) — that's the
/// host's Phase 9 dashboard. As of Phase 8, this screen owns a
/// [ParticipantStatePublisher] that publishes this device's own
/// *meaningful* status transitions (not raw sensor readings) to
/// `participant_sessions`, so the eventual dashboard has something to
/// read. [CommunityFocusMonitorCubit] itself still never talks to the
/// network — it stays 100% local; [ParticipantStatePublisher] is the
/// bridge.
///
/// The countdown is computed locally from `session.endTime`, not polled —
/// every device reaches the same wall-clock instant independently, which
/// is the entire point of an authoritative end time (spec Part 13). Both
/// the countdown ticker and [CommunityFocusMonitorCubit]'s alarm-duration
/// cap are bounded/injectable, for the same reason every other repeating
/// timer in this app is: never a silent risk to `pumpAndSettle()`.
///
/// [focusMonitorCubit] is provided via `BlocProvider.value`, not
/// `BlocProvider(create: ...)` — this widget's constructor already owns
/// creating it (the usual constructor-injection-with-`sl`-fallback
/// pattern), so `.value` is the semantically correct choice for an
/// already-existing instance (`create:` is for letting the provider
/// instantiate *and* dispose it itself). One consequence: `.value`
/// deliberately does **not** auto-dispose, so this widget closes the
/// Cubit itself in [State.dispose].
class CommunitySessionPage extends StatefulWidget {
  CommunitySessionPage({
    super.key,
    required this.args,
    CommunitySessionRepository? communitySessionRepository,
    CommunityFocusMonitorCubit? focusMonitorCubit,
    this.tickInterval = const Duration(seconds: 1),
    this.dashboardPollInterval = const Duration(seconds: 5),
    this.publishMaxAttempts = 3,
    this.publishRetryDelay = const Duration(seconds: 2),
  }) : communitySessionRepository =
           communitySessionRepository ?? sl<CommunitySessionRepository>(),
       focusMonitorCubit =
           focusMonitorCubit ?? sl<CommunityFocusMonitorCubit>();

  final CommunitySessionArgs args;
  final CommunitySessionRepository communitySessionRepository;
  final CommunityFocusMonitorCubit focusMonitorCubit;
  final Duration tickInterval;

  /// Host-only (spec Phase 9): how often the dashboard re-fetches
  /// `participant_sessions` — same poll-not-realtime pattern
  /// `WaitingRoomPage.pollInterval` already uses, same default.
  final Duration dashboardPollInterval;

  /// Passed straight through to [ParticipantStatePublisher] — see its doc
  /// comment (spec Phase 10).
  final int publishMaxAttempts;
  final Duration publishRetryDelay;

  @override
  State<CommunitySessionPage> createState() => _CommunitySessionPageState();
}

class _CommunitySessionPageState extends State<CommunitySessionPage> {
  Timer? _ticker;
  Duration _remaining = Duration.zero;
  bool _ending = false;
  late final ParticipantStatePublisher _publisher;

  @override
  void initState() {
    super.initState();
    _updateRemaining();
    _ticker = Timer.periodic(widget.tickInterval, (_) => _updateRemaining());
    // Records this device's presence for the session — idempotent, and
    // failure here isn't shown to the user: the countdown itself doesn't
    // depend on it, only later phases' host-visible roster does.
    widget.communitySessionRepository.joinSession(
      communitySessionId: widget.args.session.id,
      userId: widget.args.currentUserId,
    );
    _publisher = ParticipantStatePublisher(
      monitorCubit: widget.focusMonitorCubit,
      repository: widget.communitySessionRepository,
      communitySessionId: widget.args.session.id,
      userId: widget.args.currentUserId,
      maxAttempts: widget.publishMaxAttempts,
      retryDelay: widget.publishRetryDelay,
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _publisher.dispose();
    widget.focusMonitorCubit.close();
    super.dispose();
  }

  void _updateRemaining() {
    final endTime = widget.args.session.endTime;
    if (endTime == null) return;
    final remaining = endTime.difference(DateTime.now());
    if (!mounted) return;
    final clamped = remaining.isNegative ? Duration.zero : remaining;
    setState(() => _remaining = clamped);
    if (clamped == Duration.zero) {
      _ticker?.cancel();
      // The one unambiguous "this participant is done" signal available
      // on this screen. Ending early via [_endSession] is host-only and
      // already updates `community_sessions.status` directly; it
      // deliberately does not also write every participant's row here
      // (RLS only lets a participant update their own).
      _publisher.publishCompletion(
        violationCount: widget.focusMonitorCubit.state.violationCount,
      );
    }
  }

  Future<void> _endSession() async {
    // Host-only and irreversible for everyone in the room — the doc is
    // explicit that this is a distinct, more consequential action than a
    // participant leaving their own session, so it gets its own copy and
    // its own confirmation rather than reusing the personal-session dialog.
    final confirmed = await GlassDialog.confirm(
      context,
      title: 'End Session?',
      message: 'This will end the community session for all participants.',
      cancelLabel: 'Cancel',
      confirmLabel: 'End Session',
    );
    if (!confirmed) return;
    if (!mounted) return;

    setState(() => _ending = true);
    final result = await widget.communitySessionRepository.endSessionEarly(
      widget.args.session.id,
    );
    if (!mounted) return;
    setState(() => _ending = false);

    result.fold(
      (_) => context.goNamed(AppRoutes.communityName),
      (failure) => ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(userFacingMessage(failure)))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return AmbientBackground(
      child: BlocProvider<CommunityFocusMonitorCubit>.value(
        // `ObjectKey`, not the default — without a key tied to this specific
        // *instance*, `provider`'s InheritedProvider Element has been
        // observed to key its subscription by type alone once more than one
        // `CommunityFocusMonitorCubit` instance is provided across a test
        // run, leaving every instance after the first unable to notify
        // `BlocBuilder` of further state changes despite the Cubit's own
        // state being provably correct. Confirmed via direct experimentation
        // (see `community_session_monitor_display_test.dart`'s doc comment).
        key: ObjectKey(widget.focusMonitorCubit),
        value: widget.focusMonitorCubit,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(title: Text(widget.args.room.name)),
          // A plain `Center`d, `mainAxisSize.min` column was enough through
          // Phase 8 — the host's dashboard (Phase 9) below can genuinely
          // overflow a small screen with more than a couple of
          // participants, so this screen switched to a `SingleChildScrollView`
          // for everyone rather than only for hosts, to avoid two different
          // body shapes for one page.
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // One-shot entrance, safe against this screen's
                  // per-second `_updateRemaining` rebuilds for the same
                  // reason as `ActiveFocusView`'s — see its doc comment.
                  FadeSlideIn(
                    child: HeroCard(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Focus is active',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: palette.heroOnSurfaceMuted),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            formatDuration(_remaining),
                            style: AppTypography.timer(palette.heroOnSurface),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          const _MonitorStatusSection(),
                        ],
                      ),
                    ),
                  ),
                  if (widget.args.isHost) ...[
                    const SizedBox(height: AppSpacing.xl),
                    SecondaryActionButton(
                      label: _ending ? 'Ending…' : 'End Session',
                      tint: palette.violation,
                      onPressed: _ending ? null : _endSession,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    const Hairline(),
                    const SizedBox(height: AppSpacing.lg),
                    const SectionLabel('Participants'),
                    const SizedBox(height: AppSpacing.sm),
                    _ParticipantDashboardSection(
                      communitySessionRepository:
                          widget.communitySessionRepository,
                      communitySessionId: widget.args.session.id,
                      currentUserId: widget.args.currentUserId,
                      pollInterval: widget.dashboardPollInterval,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// This device's local placement/violation status — the direct
/// counterpart to Personal Mode's Active/Violation views, minimized to a
/// status line rather than a separate screen (spec Part 18's own example
/// shows the countdown and "Phone secured · Face-down" coexisting on one
/// screen, not as separate steps).
class _MonitorStatusSection extends StatelessWidget {
  const _MonitorStatusSection();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return BlocBuilder<CommunityFocusMonitorCubit, CommunityFocusMonitorState>(
      builder: (context, state) {
        final failure = state.physicalState.failure;

        if (failure != null) {
          return Text(
            'Monitoring unavailable: ${userFacingMessage(failure)}',
            textAlign: TextAlign.center,
            style: TextStyle(color: palette.violation),
          );
        }

        final (title, subtitle, color) = switch (state.status) {
          CommunityMonitorStatus.waitingForPlacement ||
          CommunityMonitorStatus.arming => (
            'Place your phone face-down',
            'Not secured yet',
            palette.heroOnSurfaceMuted,
          ),
          CommunityMonitorStatus.secured => (
            'Phone secured',
            phoneStateLabel(state.physicalState.state),
            palette.secure,
          ),
          CommunityMonitorStatus.violation => (
            'Phone picked up',
            'Place your phone face-down to resume',
            palette.violation,
          ),
          CommunityMonitorStatus.resuming => (
            'Resuming…',
            '',
            palette.heroOnSurfaceMuted,
          ),
        };

        return Column(
          children: [
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(color: color),
            ),
            if (subtitle.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: palette.heroOnSurfaceMuted,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// The host dashboard (spec Phase 9) — everyone *else's* currently
/// published state, read back from `participant_sessions`. The host's own
/// row is deliberately excluded: [_MonitorStatusSection] above already
/// shows it, and repeating it here would just be a redundant row.
///
/// Polls on [pollInterval] rather than a Supabase Realtime subscription —
/// the same deliberate choice `WaitingRoomPage` already made for its own
/// roster/session-start checks (see its doc comment): one plain repeated
/// query, injectable interval, cancelled in `dispose()`, no new
/// streams/channels pattern introduced into this codebase just for one
/// screen.
class _ParticipantDashboardSection extends StatefulWidget {
  const _ParticipantDashboardSection({
    required this.communitySessionRepository,
    required this.communitySessionId,
    required this.currentUserId,
    required this.pollInterval,
  });

  final CommunitySessionRepository communitySessionRepository;
  final String communitySessionId;
  final String currentUserId;
  final Duration pollInterval;

  @override
  State<_ParticipantDashboardSection> createState() =>
      _ParticipantDashboardSectionState();
}

class _ParticipantDashboardSectionState
    extends State<_ParticipantDashboardSection> {
  List<ParticipantStatus>? _participants;
  String? _errorMessage;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _refresh();
    _pollTimer = Timer.periodic(widget.pollInterval, (_) => _refresh());
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    final result = await widget.communitySessionRepository.getParticipantStates(
      widget.communitySessionId,
    );
    if (!mounted) return;
    result.fold(
      (all) => setState(() {
        _participants = all
            .where((p) => p.userId != widget.currentUserId)
            .toList();
        _errorMessage = null;
      }),
      // A silent background poll failing shouldn't interrupt the host
      // with an error every `pollInterval` — same reasoning as
      // `WaitingRoomPage._checkForActiveSession`'s swallowed poll
      // failures. Unlike that one, this poll does have visible state to
      // fall back to: it just keeps showing the last-known list.
      (_) => setState(() => _errorMessage = 'Could not refresh participants.'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final scheme = Theme.of(context).colorScheme;
    final participants = _participants;

    if (participants == null) {
      return const SizedBox.shrink();
    }
    if (participants.isEmpty) {
      return Text(
        'No one else here yet.',
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: palette.onSurfaceMuted),
      );
    }

    // Exception-oriented, not a wall of equally-loud colored cards: a
    // quiet summary of the normal states, an exception line that's the
    // only thing allowed to stand out, then a plain list where color is
    // reserved for the rows that actually need attention. "12 focusing,
    // 2 secured, 1 preparing, ⚠ 1 violation" — not "12 green cards."
    final violationCount = participants
        .where((p) => p.state == ParticipantSessionState.violation)
        .length;
    final counts = <String, int>{};
    for (final p in participants) {
      if (p.state == ParticipantSessionState.violation) continue;
      final (label, _) = participantStatusLabel(p.state, scheme);
      counts[label] = (counts[label] ?? 0) + 1;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.xs,
          children: [
            for (final entry in counts.entries)
              Text(
                '${entry.value} ${entry.key}',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: palette.onSurfaceMuted),
              ),
            if (violationCount > 0)
              Text(
                '⚠ $violationCount ${violationCount == 1 ? 'violation' : 'violations'}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: palette.violation,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        for (final participant in participants) ...[
          _ParticipantRow(participant: participant),
          const Hairline(),
        ],
        if (_errorMessage != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(_errorMessage!, style: TextStyle(color: palette.violation)),
        ],
      ],
    );
  }
}

class _ParticipantRow extends StatelessWidget {
  const _ParticipantRow({required this.participant});

  final ParticipantStatus participant;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final scheme = Theme.of(context).colorScheme;
    final isViolation = participant.state == ParticipantSessionState.violation;
    final (label, _) = participantStatusLabel(participant.state, scheme);
    final statusText = participant.violationCount > 0
        ? '$label · ${participant.violationCount}'
        : label;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: Text(
              participant.displayName,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          Text(
            statusText,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: isViolation ? palette.violation : palette.onSurfaceMuted,
              fontWeight: isViolation ? FontWeight.w600 : null,
            ),
          ),
        ],
      ),
    );
  }
}
