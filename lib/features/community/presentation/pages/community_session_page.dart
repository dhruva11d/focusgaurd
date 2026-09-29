import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injector.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../core/error/user_facing_message.dart';
import '../../../focus_session/presentation/widgets/focus_session_formatting.dart';
import '../../domain/entities/community_monitor_status.dart';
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
  }) : communitySessionRepository = communitySessionRepository ?? sl<CommunitySessionRepository>(),
       focusMonitorCubit = focusMonitorCubit ?? sl<CommunityFocusMonitorCubit>();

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
      _publisher.publishCompletion(violationCount: widget.focusMonitorCubit.state.violationCount);
    }
  }

  Future<void> _endSession() async {
    setState(() => _ending = true);
    final result = await widget.communitySessionRepository.endSessionEarly(widget.args.session.id);
    if (!mounted) return;
    setState(() => _ending = false);

    result.fold(
      (_) => context.goNamed(AppRoutes.communityName),
      (failure) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(userFacingMessage(failure)))),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<CommunityFocusMonitorCubit>.value(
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
        appBar: AppBar(title: Text(widget.args.room.name)),
        // A plain `Center`d, `mainAxisSize.min` column was enough through
        // Phase 8 — the host's dashboard (Phase 9) below can genuinely
        // overflow a small screen with more than a couple of
        // participants, so this screen switched to a `SingleChildScrollView`
        // for everyone rather than only for hosts, to avoid two different
        // body shapes for one page.
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(formatDuration(_remaining), style: Theme.of(context).textTheme.displayMedium),
                const SizedBox(height: 8),
                Text('Focus is active', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 24),
                const _MonitorStatusSection(),
                if (widget.args.isHost) ...[
                  const SizedBox(height: 32),
                  FilledButton(
                    onPressed: _ending ? null : _endSession,
                    child: _ending
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('End Session'),
                  ),
                  const SizedBox(height: 32),
                  const Divider(),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Participants', style: Theme.of(context).textTheme.titleMedium),
                  ),
                  const SizedBox(height: 8),
                  _ParticipantDashboardSection(
                    communitySessionRepository: widget.communitySessionRepository,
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
    final scheme = Theme.of(context).colorScheme;
    return BlocBuilder<CommunityFocusMonitorCubit, CommunityFocusMonitorState>(
      builder: (context, state) {
        final failure = state.physicalState.failure;

        if (failure != null) {
          return Text(
            'Monitoring unavailable: ${userFacingMessage(failure)}',
            textAlign: TextAlign.center,
            style: TextStyle(color: scheme.error),
          );
        }

        final (title, subtitle, color) = switch (state.status) {
          CommunityMonitorStatus.waitingForPlacement || CommunityMonitorStatus.arming => (
            'Place your phone face-down',
            'Not secured yet',
            scheme.outline,
          ),
          CommunityMonitorStatus.secured => (
            'Phone secured',
            phoneStateLabel(state.physicalState.state),
            scheme.primary,
          ),
          CommunityMonitorStatus.violation => (
            'Phone picked up',
            'Place your phone face-down to resume',
            scheme.error,
          ),
          CommunityMonitorStatus.resuming => ('Resuming…', '', scheme.outline),
        };

        return Column(
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: color)),
            if (subtitle.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(subtitle, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: scheme.outline)),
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
  State<_ParticipantDashboardSection> createState() => _ParticipantDashboardSectionState();
}

class _ParticipantDashboardSectionState extends State<_ParticipantDashboardSection> {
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
    final result = await widget.communitySessionRepository.getParticipantStates(widget.communitySessionId);
    if (!mounted) return;
    result.fold(
      (all) => setState(() {
        _participants = all.where((p) => p.userId != widget.currentUserId).toList();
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
    final scheme = Theme.of(context).colorScheme;
    final participants = _participants;

    if (participants == null) {
      return const SizedBox.shrink();
    }
    if (participants.isEmpty) {
      return Text('No one else here yet.', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: scheme.outline));
    }

    return Column(
      children: [
        for (final participant in participants)
          Card(
            child: ListTile(
              title: Text(participant.displayName),
              trailing: Builder(
                builder: (context) {
                  final (label, color) = participantStatusLabel(participant.state, scheme);
                  return Text(
                    participant.violationCount > 0 ? '$label · ${participant.violationCount}' : label,
                    style: TextStyle(color: color),
                  );
                },
              ),
            ),
          ),
        if (_errorMessage != null) ...[
          const SizedBox(height: 8),
          Text(_errorMessage!, style: TextStyle(color: scheme.error)),
        ],
      ],
    );
  }
}
