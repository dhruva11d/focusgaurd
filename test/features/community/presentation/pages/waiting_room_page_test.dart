import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:untitled5/app/router/app_routes.dart';
import 'package:untitled5/app/theme/app_theme.dart';
import 'package:untitled5/core/error/app_failure.dart';
import 'package:untitled5/core/error/result.dart';
import 'package:untitled5/features/community/domain/entities/room_participant.dart';
import 'package:untitled5/features/community/presentation/community_session_args.dart';
import 'package:untitled5/features/community/presentation/pages/waiting_room_page.dart';
import 'package:untitled5/features/community/presentation/waiting_room_args.dart';

import '../../fake_community_session_repository.dart';
import '../../fake_room_repository.dart';
import 'package:untitled5/design/primary_action_button.dart';

void main() {
  late FakeRoomRepository roomRepository;
  late FakeCommunitySessionRepository communitySessionRepository;
  CommunitySessionArgs? navigatedWithSession;

  setUp(() {
    roomRepository = FakeRoomRepository();
    communitySessionRepository = FakeCommunitySessionRepository();
    navigatedWithSession = null;
  });

  // Every test here uses a HOST args unless a test specifically needs a
  // participant — a host never starts the poll timer (see
  // `WaitingRoomPage.isHost`), so most tests don't need to worry about a
  // pending `Timer.periodic` at test end. Tests that do exercise the
  // participant/poll path clean it up explicitly (see below).
  WaitingRoomArgs hostArgs({int hostDurationSeconds = 1500}) => WaitingRoomArgs(
    room: fakeRoom(hostId: 'host-1'),
    currentUserId: 'host-1',
    hostDurationSeconds: hostDurationSeconds,
  );

  Widget harness(WaitingRoomArgs args, {Duration pollInterval = const Duration(seconds: 5)}) {
    final router = GoRouter(
      initialLocation: AppRoutes.waitingRoom,
      routes: [
        GoRoute(
          path: AppRoutes.waitingRoom,
          name: AppRoutes.waitingRoomName,
          builder: (_, _) => WaitingRoomPage(
            args: args,
            roomRepository: roomRepository,
            communitySessionRepository: communitySessionRepository,
            pollInterval: pollInterval,
          ),
        ),
        GoRoute(
          path: AppRoutes.community,
          name: AppRoutes.communityName,
          builder: (_, _) => const Placeholder(key: ValueKey('community')),
        ),
        GoRoute(
          path: AppRoutes.communitySession,
          name: AppRoutes.communitySessionName,
          builder: (_, state) {
            navigatedWithSession = state.extra as CommunitySessionArgs;
            return const Placeholder(key: ValueKey('communitySession'));
          },
        ),
      ],
    );
    return MaterialApp.router(theme: AppTheme.dark(), routerConfig: router);
  }

  testWidgets('shows the room name and formatted code', (tester) async {
    await tester.pumpWidget(harness(hostArgs()));
    await tester.pump();

    expect(find.text('Test Room'), findsOneWidget);
    expect(find.text('482 913'), findsOneWidget);
  });

  testWidgets('shows an empty state when no one else is in the room yet', (tester) async {
    await tester.pumpWidget(harness(hostArgs()));
    await tester.pump();

    expect(find.text('No one here yet.'), findsOneWidget);
  });

  testWidgets('lists roster participants with their role', (tester) async {
    roomRepository.getRosterResult = (_) => Result.success([
      RoomParticipant(userId: 'host-1', displayName: 'Dhruva', role: RoomMemberRole.host, joinedAt: DateTime(2026, 1, 1)),
      RoomParticipant(
        userId: 'user-2',
        displayName: 'Rahul',
        role: RoomMemberRole.participant,
        joinedAt: DateTime(2026, 1, 1, 0, 1),
      ),
    ]);

    await tester.pumpWidget(harness(hostArgs()));
    await tester.pump();

    expect(find.text('Dhruva'), findsOneWidget);
    expect(find.text('Host'), findsOneWidget);
    expect(find.text('Rahul'), findsOneWidget);
    expect(find.text('Participant'), findsOneWidget);
  });

  testWidgets('shows a friendly error message when the roster fails to load', (tester) async {
    roomRepository.getRosterResult = (_) => const Result.failure(NetworkFailure('offline'));

    await tester.pumpWidget(harness(hostArgs()));
    await tester.pump();

    expect(find.textContaining('Couldn\'t connect'), findsOneWidget);
  });

  testWidgets('the close button navigates back to Community home', (tester) async {
    await tester.pumpWidget(harness(hostArgs()));
    await tester.pump();

    await tester.tap(find.byTooltip('Back to Community'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('community')), findsOneWidget);
  });

  group('host: Start Session', () {
    testWidgets('shows a Start Session button for the host', (tester) async {
      await tester.pumpWidget(harness(hostArgs()));
      await tester.pump();

      expect(find.widgetWithText(PrimaryActionButton, 'Start Session'), findsOneWidget);
    });

    testWidgets('tapping Start Session starts the session with the collected duration and navigates', (
      tester,
    ) async {
      await tester.pumpWidget(harness(hostArgs(hostDurationSeconds: 900)));
      await tester.pump();

      await tester.tap(find.widgetWithText(PrimaryActionButton, 'Start Session'));
      await tester.pump();
      await tester.pump();

      expect(find.byKey(const ValueKey('communitySession')), findsOneWidget);
      expect(navigatedWithSession?.session.durationSeconds, 900);
    });

    testWidgets('shows an error and stays on screen when starting fails', (tester) async {
      communitySessionRepository.startSessionResult = ({required roomId, required durationSeconds}) =>
          const Result.failure(UnexpectedFailure('boom'));

      await tester.pumpWidget(harness(hostArgs()));
      await tester.pump();

      await tester.tap(find.widgetWithText(PrimaryActionButton, 'Start Session'));
      await tester.pump();
      await tester.pump();

      expect(find.textContaining('Something went wrong'), findsOneWidget);
      expect(find.byKey(const ValueKey('communitySession')), findsNothing);
    });
  });

  group('participant: session-start discovery', () {
    // These construct a non-host WaitingRoomPage, which starts a poll
    // Timer.periodic in initState — flutter_test fails a test that ends
    // with a pending Timer, so every test here either lets the widget
    // navigate away (which cancels it) or explicitly disposes the tree
    // with a trailing pumpWidget before the test body returns.
    WaitingRoomArgs participantArgs() =>
        WaitingRoomArgs(room: fakeRoom(hostId: 'host-1'), currentUserId: 'participant-1');

    testWidgets('does not show a Start Session button for a participant', (tester) async {
      await tester.pumpWidget(harness(participantArgs()));
      await tester.pump();

      expect(find.widgetWithText(PrimaryActionButton, 'Start Session'), findsNothing);

      await tester.pumpWidget(const SizedBox()); // dispose — cancels the poll timer
    });

    testWidgets('navigates immediately if a session is already active on load', (tester) async {
      communitySessionRepository.getActiveSessionResult = (_) => Result.success(fakeCommunitySession());

      await tester.pumpWidget(harness(participantArgs()));
      await tester.pump();
      await tester.pump();

      expect(find.byKey(const ValueKey('communitySession')), findsOneWidget);
    });

    testWidgets('polling discovers a session the host starts later and navigates automatically', (tester) async {
      // `flutter test` runs under AutomatedTestWidgetsFlutterBinding, which
      // fakes the clock for the whole test zone — Timer.periodic only
      // fires when that fake clock is advanced via `tester.pump(duration)`.
      // A bare `Future.delayed()` here would never resolve on its own
      // (learned the hard way: it hung for 6 minutes before flutter_test's
      // own watchdog killed it).
      await tester.pumpWidget(harness(participantArgs(), pollInterval: const Duration(milliseconds: 50)));
      await tester.pump();

      expect(find.byKey(const ValueKey('communitySession')), findsNothing);

      communitySessionRepository.getActiveSessionResult = (_) => Result.success(fakeCommunitySession());
      await tester.pump(const Duration(milliseconds: 60));
      await tester.pump();
      await tester.pump();

      expect(find.byKey(const ValueKey('communitySession')), findsOneWidget);
    });
  });
}
