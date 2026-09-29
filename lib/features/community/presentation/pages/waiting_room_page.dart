import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injector.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../core/error/user_facing_message.dart';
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
       communitySessionRepository = communitySessionRepository ?? sl<CommunitySessionRepository>();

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
      _pollTimer = Timer.periodic(widget.pollInterval, (_) => _checkForActiveSession());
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
    final result = await widget.communitySessionRepository.getActiveSession(widget.args.room.id);
    if (!mounted) return;
    result.fold((session) {
      if (session == null) return;
      _pollTimer?.cancel();
      context.goNamed(
        AppRoutes.communitySessionName,
        extra: CommunitySessionArgs(session: session, room: widget.args.room, currentUserId: widget.args.currentUserId),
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
        extra: CommunitySessionArgs(session: session, room: widget.args.room, currentUserId: widget.args.currentUserId),
      ),
      (failure) =>
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(userFacingMessage(failure)))),
    );
  }
//
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final formattedCode = '${widget.args.room.code.substring(0, 3)} ${widget.args.room.code.substring(3)}';

    return Scaffold(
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
                  padding: const EdgeInsets.all(20),
                  children: [
                    Center(
                      child: Column(
                        children: [
                          Text(
                            'ROOM CODE',
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(letterSpacing: 2),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            formattedCode,
                            style: Theme.of(
                              context,
                            ).textTheme.headlineMedium?.copyWith(letterSpacing: 4, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                    Text('Participants', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    if (_errorMessage != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(_errorMessage!, style: TextStyle(color: scheme.error)),
                      )
                    else if (_roster == null)
                      const SizedBox.shrink()
                    else if (_roster!.isEmpty)
                      Text(
                        'No one here yet.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: scheme.outline),
                      )
                    else
                      for (final participant in _roster!)
                        Card(
                          child: ListTile(
                            leading: Icon(
                              participant.role == RoomMemberRole.host ? Icons.star_outline : Icons.person_outline,
                            ),
                            title: Text(participant.displayName),
                            subtitle: Text(participant.role == RoomMemberRole.host ? 'Host' : 'Participant'),
                          ),
                        ),
                  ],
                ),
              ),
            ),
            if (widget.isHost)
              Padding(
                padding: const EdgeInsets.all(20),
                child: FilledButton(
                  onPressed: _starting ? null : _startSession,
                  child: _starting
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Start Session'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
