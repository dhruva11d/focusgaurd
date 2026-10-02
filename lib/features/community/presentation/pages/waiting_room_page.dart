import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injector.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/error/user_facing_message.dart';
import '../../../../design/ambient_background.dart';
import '../../../../design/hairline.dart';
import '../../../../design/primary_action_button.dart';
import '../../../../design/section_label.dart';
import '../../domain/entities/room_participant.dart';
import '../../domain/repositories/community_session_repository.dart';
import '../../domain/repositories/room_repository.dart';
import '../community_session_args.dart';
import '../waiting_room_args.dart';

/// The room's roster after creating or joining it (spec Part 11), plus
/// (Phase 6) the host's "Start Session" action and — for everyone else —
/// automatic discovery once the host does.
///
/// The roster itself is still a one-time fetch plus pull-to-refresh (no
/// live updates — Phase 8/9 scope). Session-start discovery is different:
/// a participant sitting here with no signal that the host started would
/// be a real, not just theoretical, usability problem in a classroom, so
/// non-host devices poll [CommunitySessionRepository.getActiveSession] on
/// [pollInterval] while this screen is visible. This is deliberately not
/// Supabase Realtime — a plain repeated query — but it *is* an automatic
/// background timer, so it gets the same care as every other repeating
/// timer in this app: injectable interval, cancelled in `dispose()`, and
/// cancelled again the instant a session is found (before navigating)."
class WaitingRoomPage extends StatefulWidget {
  WaitingRoomPage({
    super.key,
    required this.args,
    RoomRepository? roomRepository,
    CommunitySessionRepository? communitySessionRepository,
    this.pollInterval = const Duration(seconds: 5),
  }) : roomRepository = roomRepository ?? sl<RoomRepository>(),
       communitySessionRepository =
           communitySessionRepository ?? sl<CommunitySessionRepository>();

  final WaitingRoomArgs args;
  final RoomRepository roomRepository;
  final CommunitySessionRepository communitySessionRepository;
  final Duration pollInterval;

  bool get isHost => args.currentUserId == args.room.hostId;

  @override
  State<WaitingRoomPage> createState() => _WaitingRoomPageState();
}

class _WaitingRoomPageState extends State<WaitingRoomPage> {
  List<RoomParticipant>? _roster;
  String? _errorMessage;
  bool _starting = false;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _loadRoster();
    _checkForActiveSession();
    if (!widget.isHost) {
      _pollTimer = Timer.periodic(
        widget.pollInterval,
        (_) => _checkForActiveSession(),
      );
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadRoster() async {
    final result = await widget.roomRepository.getRoster(widget.args.room.id);
    if (!mounted) return;
    result.fold(
      (roster) => setState(() {
        _roster = roster;
        _errorMessage = null;
      }),
      (failure) => setState(() => _errorMessage = userFacingMessage(failure)),
    );
  }

  /// Also called once on load (not just by the poll timer) so returning to
  /// an already-active room goes straight to it instead of showing a stale
  /// "Start Session" button. Poll failures are swallowed deliberately — a
  /// transient hiccup on a silent background check shouldn't interrupt the
  /// user with an error every [WaitingRoomPage.pollInterval].
  Future<void> _checkForActiveSession() async {
    final result = await widget.communitySessionRepository.getActiveSession(
      widget.args.room.id,
    );
    if (!mounted) return;
    result.fold((session) {
      if (session == null) return;
      _pollTimer?.cancel();
      context.goNamed(
        AppRoutes.communitySessionName,
        extra: CommunitySessionArgs(
          session: session,
          room: widget.args.room,
          currentUserId: widget.args.currentUserId,
        ),
      );
    }, (_) {});
  }

  Future<void> _startSession() async {
    final durationSeconds = widget.args.hostDurationSeconds;
    if (durationSeconds == null) return;

    setState(() => _starting = true);
    final result = await widget.communitySessionRepository.startSession(
      roomId: widget.args.room.id,
      durationSeconds: durationSeconds,
    );
    if (!mounted) return;
    setState(() => _starting = false);

    result.fold(
      (session) => context.goNamed(
        AppRoutes.communitySessionName,
        extra: CommunitySessionArgs(
          session: session,
          room: widget.args.room,
          currentUserId: widget.args.currentUserId,
        ),
      ),
      (failure) => ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(userFacingMessage(failure)))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final formattedCode =
        '${widget.args.room.code.substring(0, 3)} ${widget.args.room.code.substring(3)}';

    return AmbientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(widget.args.room.name),
          leading: IconButton(
            icon: const Icon(Icons.close),
            tooltip: 'Back to Community',
            onPressed: () => context.goNamed(AppRoutes.communityName),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _loadRoster,
                  child: ListView(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    children: [
                      Center(
                        child: Column(
                          children: [
                            Text(
                              'ROOM CODE',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              formattedCode,
                              style: Theme.of(context).textTheme.displayLarge
                                  ?.copyWith(letterSpacing: 4),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                      const SectionLabel('Participants'),
                      const SizedBox(height: AppSpacing.sm),
                      if (_errorMessage != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.sm,
                          ),
                          child: Text(
                            _errorMessage!,
                            style: TextStyle(color: palette.violation),
                          ),
                        )
                      else if (_roster == null)
                        const SizedBox.shrink()
                      else if (_roster!.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.sm,
                          ),
                          child: Column(
                            children: [
                              Image.asset(
                                'assets/images/two empty chairs.png',
                                height: 160,
                                fit: BoxFit.contain,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                'No one here yet.',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: palette.onSurfaceMuted),
                              ),
                            ],
                          ),
                        )
                      else
                        for (final participant in _roster!) ...[
                          _ParticipantRow(participant: participant),
                          const Hairline(),
                        ],
                    ],
                  ),
                ),
              ),
              if (widget.isHost)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: PrimaryActionButton(
                    label: _starting ? 'Starting…' : 'Start Session',
                    onPressed: _starting ? null : _startSession,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ParticipantRow extends StatelessWidget {
  const _ParticipantRow({required this.participant});

  final RoomParticipant participant;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isHost = participant.role == RoomMemberRole.host;
    final color = isHost ? palette.pending : palette.onSurfaceMuted;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Icon(
            isHost ? Icons.star_outline : Icons.person_outline,
            color: color,
            size: 22,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  participant.displayName,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                Text(
                  isHost ? 'Host' : 'Participant',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
