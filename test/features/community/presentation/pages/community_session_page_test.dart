import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:untitled5/app/router/app_routes.dart';
import 'package:untitled5/app/theme/app_theme.dart';
import 'package:untitled5/core/error/app_failure.dart';
import 'package:untitled5/core/error/result.dart';
import 'package:untitled5/features/community/domain/entities/participant_session_state.dart';
import 'package:untitled5/features/community/domain/entities/participant_status.dart';
import 'package:untitled5/features/community/presentation/community_session_args.dart';
import 'package:untitled5/features/community/presentation/cubit/community_focus_monitor_cubit.dart';
import 'package:untitled5/features/community/presentation/pages/community_session_page.dart';

import '../../../alarm/fake_alarm_player.dart';
import '../../../call_state/fake_call_state_repository.dart';
import '../../../physical_state/fake_physical_state_repository.dart';
import '../../fake_community_session_repository.dart';
import '../../fake_room_repository.dart';
import 'package:untitled5/design/secondary_action_button.dart';

/// Every test constructs a real `Timer.periodic` ticker (`initState`
/// always starts one, regardless of host/participant) plus a
/// `CommunityFocusMonitorCubit` that starts monitoring immediately —
/// flutter_test fails a test that ends with a pending Timer or open
/// stream, so every test either navigates away or disposes the widget
/// tree at the end with a trailing `pumpWidget`, and `tearDown` disposes
/// the fake repositories' stream controllers.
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

  Widget harness({
    required bool asHost,
    Duration tickInterval = const Duration(seconds: 1),
    Duration dashboardPollInterval = const Duration(seconds: 5),
  }) {
    final args = CommunitySessionArgs(
      session: fakeCommunitySession(endTime: DateTime.now().add(const Duration(minutes: 5))),
      room: fakeRoom(hostId: 'host-1'),
      currentUserId: asHost ? 'host-1' : 'participant-1',
    );
    final router = GoRouter(
      initialLocation: AppRoutes.communitySession,
      routes: [
        GoRoute(
          path: AppRoutes.communitySession,
          name: AppRoutes.communitySessionName,
          builder: (_, _) => CommunitySessionPage(
            args: args,
            communitySessionRepository: communitySessionRepository,
            focusMonitorCubit: focusMonitorCubit,
            tickInterval: tickInterval,
            dashboardPollInterval: dashboardPollInterval,
          ),
        ),
        GoRoute(
          path: AppRoutes.community,
          name: AppRoutes.communityName,
          builder: (_, _) => const Placeholder(key: ValueKey('community')),
        ),
      ],
    );
    return MaterialApp.router(theme: AppTheme.dark(), routerConfig: router);
  }

  testWidgets('shows a countdown in mm:ss format and "Focus is active"', (tester) async {
    await tester.pumpWidget(harness(asHost: false));
    await tester.pump();

    expect(find.textContaining(RegExp(r'^\d{1,2}:\d{2}$')), findsOneWidget);
    expect(find.text('Focus is active'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('records this device as present via joinSession on load', (tester) async {
    await tester.pumpWidget(harness(asHost: false));
    await tester.pump();

    expect(communitySessionRepository.lastJoinedSessionId, 'session-1');
    expect(communitySessionRepository.lastJoinedUserId, 'participant-1');

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('shows End Session for the host', (tester) async {
    await tester.pumpWidget(harness(asHost: true));
    await tester.pump();

    expect(find.widgetWithText(SecondaryActionButton, 'End Session'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('does not show End Session for a participant', (tester) async {
    await tester.pumpWidget(harness(asHost: false));
    await tester.pump();

    expect(find.widgetWithText(SecondaryActionButton, 'End Session'), findsNothing);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('tapping End Session ends the session and navigates to Community home', (tester) async {
    await tester.pumpWidget(harness(asHost: true));
    await tester.pump();

    await tester.tap(find.widgetWithText(SecondaryActionButton, 'End Session'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Ending for everyone asks for confirmation first.
    expect(find.text('End Session?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'End Session'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();

    expect(communitySessionRepository.lastEndedSessionId, 'session-1');
    expect(find.byKey(const ValueKey('community')), findsOneWidget);
  });

  testWidgets('host: dashboard lists other participants with their status', (tester) async {
    communitySessionRepository.getParticipantStatesResult = (_) => const Result.success([
      ParticipantStatus(userId: 'participant-2', displayName: 'Bee', state: ParticipantSessionState.secured, violationCount: 0),
      ParticipantStatus(userId: 'participant-3', displayName: 'Cass', state: ParticipantSessionState.violation, violationCount: 2),
    ]);

    await tester.pumpWidget(harness(asHost: true));
    await tester.pump();
    await tester.pump();

    expect(find.text('Bee'), findsOneWidget);
    expect(find.text('Focused'), findsOneWidget);
    expect(find.text('Cass'), findsOneWidget);
    expect(find.text('Phone picked up · 2'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('host: dashboard excludes the host\'s own row', (tester) async {
    communitySessionRepository.getParticipantStatesResult = (_) => const Result.success([
      ParticipantStatus(userId: 'host-1', displayName: 'The Host', state: ParticipantSessionState.secured, violationCount: 0),
      ParticipantStatus(userId: 'participant-2', displayName: 'Bee', state: ParticipantSessionState.secured, violationCount: 0),
    ]);

    await tester.pumpWidget(harness(asHost: true));
    await tester.pump();
    await tester.pump();

    expect(find.text('The Host'), findsNothing);
    expect(find.text('Bee'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('host: dashboard shows an empty state when no one else has joined', (tester) async {
    await tester.pumpWidget(harness(asHost: true));
    await tester.pump();
    await tester.pump();

    expect(find.text('No one else here yet.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('participant: does not show the host dashboard section', (tester) async {
    await tester.pumpWidget(harness(asHost: false));
    await tester.pump();
    await tester.pump();

    expect(find.text('Participants'), findsNothing);
    expect(communitySessionRepository.getParticipantStatesCallCount, 0);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('host: dashboard re-polls on the configured interval', (tester) async {
    await tester.pumpWidget(harness(asHost: true, dashboardPollInterval: const Duration(seconds: 5)));
    await tester.pump();
    await tester.pump();
    expect(communitySessionRepository.getParticipantStatesCallCount, 1);

    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    expect(communitySessionRepository.getParticipantStatesCallCount, 2);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('shows an error and stays on screen when ending fails', (tester) async {
    communitySessionRepository.endSessionEarlyResult = (_) => const Result.failure(UnexpectedFailure('boom'));

    await tester.pumpWidget(harness(asHost: true));
    await tester.pump();

    await tester.tap(find.widgetWithText(SecondaryActionButton, 'End Session'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Ending for everyone asks for confirmation first.
    expect(find.text('End Session?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'End Session'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();

    expect(find.textContaining('Something went wrong'), findsOneWidget);
    expect(find.byKey(const ValueKey('community')), findsNothing);

    await tester.pumpWidget(const SizedBox());
  });
}
