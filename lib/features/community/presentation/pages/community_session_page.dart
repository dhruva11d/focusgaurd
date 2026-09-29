import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injector.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../core/error/user_facing_message.dart';
import '../../domain/repositories/community_session_repository.dart';
import '../community_session_args.dart';

/// The shared countdown (spec Part 18, Phase 6). Deliberately minimal —
/// no phone/sensor state, no other participants' status (spec Part 18:
/// "The participant should remain focused," not see a dashboard). That
/// local awareness is explicitly out of scope until the local Focus
/// Engine is connected (Phase 7); this screen only knows the authoritative
/// [CommunitySessionArgs.session] timing.
///
/// The countdown is computed locally from `session.endTime`, not polled —
/// every device reaches the same wall-clock instant independently, which
/// is the entire point of an authoritative end time (spec Part 13). The
/// redraw ticker is bounded/injectable (`tickInterval`) for the same
/// reason every other repeating timer in this app is: it must never be a
/// silent risk to `pumpAndSettle()` in tests.
class CommunitySessionPage extends StatefulWidget {
  CommunitySessionPage({
    super.key,
    required this.args,
    CommunitySessionRepository? communitySessionRepository,
    this.tickInterval = const Duration(seconds: 1),
  }) : communitySessionRepository = communitySessionRepository ?? sl<CommunitySessionRepository>();

  final CommunitySessionArgs args;
  final CommunitySessionRepository communitySessionRepository;
  final Duration tickInterval;

  @override
  State<CommunitySessionPage> createState() => _CommunitySessionPageState();
}

class _CommunitySessionPageState extends State<CommunitySessionPage> {
  Timer? _ticker;
  Duration _remaining = Duration.zero;
  bool _ending = false;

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
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _updateRemaining() {
    final endTime = widget.args.session.endTime;
    if (endTime == null) return;
    final remaining = endTime.difference(DateTime.now());
    if (!mounted) return;
    final clamped = remaining.isNegative ? Duration.zero : remaining;
    setState(() => _remaining = clamped);
    if (clamped == Duration.zero) _ticker?.cancel();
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
    return Scaffold(
      appBar: AppBar(title: Text(widget.args.room.name)),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_formatRemaining(_remaining), style: Theme.of(context).textTheme.displayMedium),
                const SizedBox(height: 8),
                Text('Focus is active', style: Theme.of(context).textTheme.titleMedium),
                if (widget.args.isHost) ...[
                  const SizedBox(height: 32),
                  FilledButton(
                    onPressed: _ending ? null : _endSession,
                    child: _ending
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('End Session'),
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

String _formatRemaining(Duration duration) {
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
  return hours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
}
