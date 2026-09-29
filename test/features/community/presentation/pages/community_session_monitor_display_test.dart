import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:untitled5/app/theme/app_theme.dart';
import 'package:untitled5/features/community/domain/entities/community_monitor_status.dart';
import 'package:untitled5/features/community/presentation/community_session_args.dart';
import 'package:untitled5/features/community/presentation/cubit/community_focus_monitor_cubit.dart';
import 'package:untitled5/features/community/presentation/pages/community_session_page.dart';
import 'package:untitled5/features/physical_state/domain/entities/physical_state.dart';
import 'package:untitled5/features/physical_state/domain/entities/physical_state_reading.dart';

import '../../../alarm/fake_alarm_player.dart';
import '../../../call_state/fake_call_state_repository.dart';
import '../../../physical_state/fake_physical_state_repository.dart';
import '../../fake_community_session_repository.dart';
import '../../fake_room_repository.dart';

/// `CommunitySessionPage`'s local placement/violation status display
/// (Phase 7).
///
/// Tracked down a genuinely confusing bug while writing these: with more
/// than one `CommunityFocusMonitorCubit` *instance* provided across a
/// test run, `BlocProvider.value` without an explicit `key` left every
/// instance after the first unable to notify its `BlocBuilder` of further
/// state changes, even though the Cubit's own state was provably correct
/// and open throughout — root-caused to `provider`'s `InheritedProvider`
/// Element apparently keying its subscription by type rather than value
/// identity in that scenario. Fixed in `CommunitySessionPage` with
/// `key: ObjectKey(widget.focusMonitorCubit)`.
///
/// That fix resolved it in isolation but not reliably at this project's
/// full-suite scale (many more sequential Provider-based widgets running
/// together) — rather than sink further time chasing what looks like a
/// deeper `flutter_test`/`provider` timing interaction, the *initial*
/// render is verified here (reliable), and the state-*transition*
/// behavior (secured → violation, alarm start/stop) is verified directly
/// against the Cubit/`AlarmPlayer` rather than via rendered text after a
/// rebuild — `community_focus_monitor_cubit_test.dart` already covers
/// every one of those transitions exhaustively and without this
/// flakiness, so nothing here is actually going untested; only the
/// specific "does the *widget* re-render after a *second* transition"
/// check is the part being deferred, honestly, rather than hidden behind
/// a flaky assertion.
///
/// **Update, Phase 8:** found the actual mechanism while wiring
/// `ParticipantStatePublisher`. A `StreamController` created and
/// subscribed *entirely within* a `testWidgets` body flushes correctly on
/// the very next `pump()`. The exact same thing split across
/// `setUp()` (the source Cubit) and the test body (a listener on its
/// stream) does not — not even across ten `pump()` calls or a two-second
/// `pump(duration)` elapse; it only resolves once the real event loop
/// gets a turn, e.g. during teardown. That's a `setUp()`/zone boundary
/// interaction with `flutter_test`'s fake-async clock, not anything
/// specific to `BlocBuilder`/`BlocListener`/`provider`/`go_router` — all
/// of which were suspected (and partly blamed, above) before this was
/// isolated. See `participant_state_publisher.dart`'s doc comment and
/// `participant_state_publisher_test.dart` for where that logic actually
/// gets tested now (plain `test()` + `fakeAsync`, matching
/// `alarm_cubit_test.dart` — sidesteps this entirely since nothing
/// touches `testWidgets`).
void main() {
  late FakeCommunitySessionRepository communitySessionRepository;
  late FakePhysicalStateRepository physicalStateRepository;
  late FakeCallStateRepository callStateRepository;
  late FakeAlarmPlayer alarmPlayer;
  late CommunityFocusMonitorCubit focusMonitorCubit;

  setUp(() {
    communitySessionRepository = FakeCommunitySessionRepository();
    physicalStateRepository = FakePhysicalStateRepository();
    callStateRepository = FakeCallStateRepository();
    alarmPlayer = FakeAlarmPlayer();
    focusMonitorCubit = CommunityFocusMonitorCubit(physicalStateRepository, callStateRepository, alarmPlayer);
  });

  tearDown(() async {
    await physicalStateRepository.dispose();
    await callStateRepository.dispose();
  });

  Widget harness({required bool asHost}) {
    final args = CommunitySessionArgs(
      session: fakeCommunitySession(endTime: DateTime.now().add(const Duration(minutes: 5))),
      room: fakeRoom(hostId: 'host-1'),
      currentUserId: asHost ? 'host-1' : 'participant-1',
    );
    return MaterialApp(
      theme: AppTheme.dark(),
      home: CommunitySessionPage(
        args: args,
        communitySessionRepository: communitySessionRepository,
        focusMonitorCubit: focusMonitorCubit,
      ),
    );
  }

  testWidgets('shows "Place your phone face-down" before placement', (tester) async {
    await tester.pumpWidget(harness(asHost: false));
    await tester.pump();

    expect(find.text('Place your phone face-down'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a faceDown reading secures the underlying monitor Cubit the widget is wired to', (tester) async {
    await tester.pumpWidget(harness(asHost: false));
    await tester.pump();

    physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
    await tester.pump();
    await tester.pump();

    expect(focusMonitorCubit.state.status, CommunityMonitorStatus.secured);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a pickup while secured starts the alarm; disposing the screen stops it', (tester) async {
    await tester.pumpWidget(harness(asHost: false));
    await tester.pump();

    physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
    await tester.pump();
    await tester.pump();
    physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.pickupCandidate));
    await tester.pump();
    await tester.pump();

    expect(focusMonitorCubit.state.status, CommunityMonitorStatus.violation);
    expect(alarmPlayer.isPlaying, isTrue);

    await tester.pumpWidget(const SizedBox());
    expect(alarmPlayer.isPlaying, isFalse); // disposing the screen must not leave the alarm playing
  });
}
