import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:untitled5/app/router/app_routes.dart';
import 'package:untitled5/app/theme/app_theme.dart';
import 'package:untitled5/core/error/app_failure.dart';
import 'package:untitled5/core/error/result.dart';
import 'package:untitled5/features/community/presentation/community_session_args.dart';
import 'package:untitled5/features/community/presentation/pages/community_session_page.dart';

import '../../fake_community_session_repository.dart';
import '../../fake_room_repository.dart';

/// Every test constructs a real `Timer.periodic` ticker (`initState`
/// always starts one, regardless of host/participant) — flutter_test fails
/// a test that ends with a pending Timer, so every test disposes the
/// widget tree at the end with a trailing `pumpWidget` rather than relying
/// on the countdown naturally reaching zero.
void main() {
  late FakeCommunitySessionRepository communitySessionRepository;

  setUp(() {
    communitySessionRepository = FakeCommunitySessionRepository();
  });

  Widget harness({
    required bool asHost,
    Duration tickInterval = const Duration(seconds: 1),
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
            tickInterval: tickInterval,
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

    expect(find.widgetWithText(FilledButton, 'End Session'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('does not show End Session for a participant', (tester) async {
    await tester.pumpWidget(harness(asHost: false));
    await tester.pump();

    expect(find.widgetWithText(FilledButton, 'End Session'), findsNothing);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('tapping End Session ends the session and navigates to Community home', (tester) async {
    await tester.pumpWidget(harness(asHost: true));
    await tester.pump();

    await tester.tap(find.widgetWithText(FilledButton, 'End Session'));
    await tester.pump();
    await tester.pump();

    expect(communitySessionRepository.lastEndedSessionId, 'session-1');
    expect(find.byKey(const ValueKey('community')), findsOneWidget);
  });

  testWidgets('shows an error and stays on screen when ending fails', (tester) async {
    communitySessionRepository.endSessionEarlyResult = (_) => const Result.failure(UnexpectedFailure('boom'));

    await tester.pumpWidget(harness(asHost: true));
    await tester.pump();

    await tester.tap(find.widgetWithText(FilledButton, 'End Session'));
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('Something went wrong'), findsOneWidget);
    expect(find.byKey(const ValueKey('community')), findsNothing);

    await tester.pumpWidget(const SizedBox());
  });
}
