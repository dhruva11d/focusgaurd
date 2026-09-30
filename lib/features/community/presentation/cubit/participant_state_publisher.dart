import 'dart:async';

import '../../../../core/error/result.dart';
import '../../domain/entities/community_monitor_status.dart';
import '../../domain/entities/participant_session_state.dart';
import '../../domain/repositories/community_session_repository.dart';
import 'community_focus_monitor_cubit.dart';
import 'community_focus_monitor_state.dart';

/// Bridges `CommunityFocusMonitorCubit`'s local-only state (spec Phase 7)
/// to `participant_sessions` (spec Phase 8) — the same "one Cubit's
/// meaningful transitions drive another action" pattern `AlarmCubit`
/// already uses for `FocusSessionCubit`, just driving a network write
/// instead of the alarm. `CommunityFocusMonitorCubit` itself still never
/// talks to Supabase; this is a separate, plain observer object that
/// `CommunitySessionPage` owns and disposes, not a Cubit and not a
/// widget.
///
/// Deliberately **not** a `BlocListener`: publishing is a side effect,
/// not rendering, so it doesn't need `BuildContext`. That also makes it
/// directly unit-testable with a plain `test()` (see
/// `participant_state_publisher_test.dart`, mirroring
/// `alarm_cubit_test.dart`'s pattern) rather than `testWidgets` — this
/// class's own stream subscription, and `CommunityFocusMonitorCubit`'s
/// upstream one, both get created inside a plain `fakeAsync` closure,
/// which sidesteps a genuinely confusing `flutter_test` behavior: a
/// stream subscription created via a widget's `initState` while the
/// stream's *source* Cubit was constructed in `setUp()` doesn't reliably
/// get flushed by `tester.pump()`, no matter how much virtual time is
/// elapsed — it only resolves once the real event loop gets a turn
/// (during teardown). Confirmed directly: a `StreamController` created
/// and subscribed entirely within a `testWidgets` body flushes correctly
/// on the very next `pump()`; the exact same setup split across
/// `setUp()`/test-body did not, across ten pumps and even a two-second
/// elapse. That's a `setUp()`/zone boundary issue, not anything specific
/// to `BlocListener`, `provider`, or `go_router` — all of which were
/// separately, and incorrectly, suspected for this same symptom earlier
/// in this project's `BlocBuilder` investigation
/// (`community_session_monitor_display_test.dart`'s doc comment).
///
/// **Offline resilience (spec Phase 10).** Every write retries a bounded
/// number of times on failure — the concrete gap this closes: most
/// transitions self-heal on their own (the *next* status change re-sends
/// the full row anyway), but the very last write, `completed`, has no
/// follow-up event to retry it, so a single network blip at exactly that
/// moment used to lose it permanently. [maxAttempts]/[retryDelay] are
/// injectable for the same reason every other timing knob in this app is
/// — tests need to run this near-instantly, not for real production
/// tuning flexibility.
///
/// A retry loop for an *older* transition must never win a race against
/// a *newer* one that already succeeded — e.g. a `violation` write stuck
/// retrying offline, while the phone is placed back down and a `secured`
/// write succeeds immediately after regaining signal, must not have the
/// stale `violation` retry land afterwards and clobber it. `_writeGeneration`
/// exists purely for this: each write captures the generation counter at
/// the moment it starts, and a retry checks it's still current before
/// each attempt, abandoning silently if a newer write has since started
/// (that newer write has its own retry loop covering the *current* state
/// already).
class ParticipantStatePublisher {
  ParticipantStatePublisher({
    required CommunityFocusMonitorCubit monitorCubit,
    required CommunitySessionRepository repository,
    required String communitySessionId,
    required String userId,
    this.maxAttempts = 3,
    this.retryDelay = const Duration(seconds: 2),
  }) : _repository = repository,
       _communitySessionId = communitySessionId,
       _userId = userId {
    _lastPublishedStatus = monitorCubit.state.status;
    _sub = monitorCubit.stream.listen(_onStateChanged);
  }

  final CommunitySessionRepository _repository;
  final String _communitySessionId;
  final String _userId;
  final int maxAttempts;
  final Duration retryDelay;

  StreamSubscription<CommunityFocusMonitorState>? _sub;
  CommunityMonitorStatus? _lastPublishedStatus;
  bool _hasSecuredOnce = false;
  bool _completionPublished = false;
  int _writeGeneration = 0;

  void _onStateChanged(CommunityFocusMonitorState state) {
    // Once completed, this participant's row shouldn't move again — a
    // pickup right as the countdown hits zero shouldn't flip a
    // `completed` row back to `violation`.
    if (_completionPublished) return;
    if (state.status == _lastPublishedStatus) return;
    _lastPublishedStatus = state.status;

    final mapped = switch (state.status) {
      CommunityMonitorStatus.waitingForPlacement ||
      CommunityMonitorStatus.arming => ParticipantSessionState.preparing,
      CommunityMonitorStatus.secured => ParticipantSessionState.secured,
      CommunityMonitorStatus.violation => ParticipantSessionState.violation,
      CommunityMonitorStatus.resuming => ParticipantSessionState.returnRequired,
    };
    final justSecured =
        state.status == CommunityMonitorStatus.secured && !_hasSecuredOnce;
    if (justSecured) _hasSecuredOnce = true;

    _publishWithRetry(
      () => _repository.updateParticipantState(
        communitySessionId: _communitySessionId,
        userId: _userId,
        state: mapped,
        violationCount: state.violationCount,
        securedAt: justSecured ? DateTime.now().toUtc() : null,
      ),
    );
  }

  /// Fires once — see `CommunitySessionPage._publishCompletion`'s doc
  /// comment for why "the local countdown reached zero" is the only
  /// completion signal published this phase.
  void publishCompletion({required int violationCount}) {
    if (_completionPublished) return;
    _completionPublished = true;
    _publishWithRetry(
      () => _repository.updateParticipantState(
        communitySessionId: _communitySessionId,
        userId: _userId,
        state: ParticipantSessionState.completed,
        violationCount: violationCount,
        completedAt: DateTime.now().toUtc(),
      ),
    );
  }

  Future<void> _publishWithRetry(Future<Result<void>> Function() write) async {
    final generation = ++_writeGeneration;
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      if (generation != _writeGeneration) return;
      final result = await write();
      if (result.isSuccess) return;
      if (attempt < maxAttempts) await Future<void>.delayed(retryDelay);
    }
  }

  void dispose() => _sub?.cancel();
}
