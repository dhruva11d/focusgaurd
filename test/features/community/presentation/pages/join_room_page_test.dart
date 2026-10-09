import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:untitled5/app/router/app_routes.dart';
import 'package:untitled5/app/theme/app_theme.dart';
import 'package:untitled5/core/error/app_failure.dart';
import 'package:untitled5/core/error/result.dart';
import 'package:untitled5/features/auth/domain/entities/account.dart';
import 'package:untitled5/features/community/presentation/pages/join_room_page.dart';
import 'package:untitled5/features/community/presentation/waiting_room_args.dart';

import '../../../auth/fake_auth_repository.dart';
import '../../fake_room_repository.dart';
import 'package:untitled5/design/primary_action_button.dart';

void main() {
  late FakeAuthRepository authRepository;
  late FakeRoomRepository roomRepository;
  WaitingRoomArgs? navigatedWithArgs;

  setUp(() {
    authRepository = FakeAuthRepository(
      account: const Account(id: 'fake-user-id', displayName: 'Dhruva', role: AccountRole.general),
    );
    roomRepository = FakeRoomRepository();
    navigatedWithArgs = null;
  });

  Widget harness() {
    final router = GoRouter(
      initialLocation: AppRoutes.joinRoom,
      routes: [
        GoRoute(
          path: AppRoutes.joinRoom,
          name: AppRoutes.joinRoomName,
          builder: (_, _) => JoinRoomPage(authRepository: authRepository, roomRepository: roomRepository),
        ),
        GoRoute(
          path: AppRoutes.waitingRoom,
          name: AppRoutes.waitingRoomName,
          builder: (_, state) {
            navigatedWithArgs = state.extra as WaitingRoomArgs;
            return const Placeholder(key: ValueKey('waitingRoom'));
          },
        ),
      ],
    );
    return MaterialApp.router(theme: AppTheme.dark(), routerConfig: router);
  }

  testWidgets('Join Room is disabled until a 6-digit code is entered', (tester) async {
    await tester.pumpWidget(harness());
    await tester.pump();

    var button = tester.widget<PrimaryActionButton>(find.widgetWithText(PrimaryActionButton, 'Join Room'));
    expect(button.onPressed, isNull);

    await tester.enterText(find.byType(TextField).first, '482913');
    await tester.pump();
    button = tester.widget<PrimaryActionButton>(find.widgetWithText(PrimaryActionButton, 'Join Room'));
    expect(button.onPressed, isNotNull);
  });

  testWidgets('non-digit characters are rejected by the input formatter', (tester) async {
    await tester.pumpWidget(harness());
    await tester.pump();

    await tester.enterText(find.byType(TextField).first, 'ab12cd');
    await tester.pump();

    final field = tester.widget<TextField>(find.byType(TextField).first);
    expect(field.controller!.text, '12');
  });

  testWidgets('has no "your name" field — the display name comes from the signed-in account', (tester) async {
    await tester.pumpWidget(harness());
    await tester.pump();

    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('joining uses the signed-in account, finds and joins the room, and navigates', (tester) async {
    await tester.pumpWidget(harness());
    await tester.pump();

    await tester.enterText(find.byType(TextField).first, '482913');
    await tester.pump();
    await tester.tap(find.widgetWithText(PrimaryActionButton, 'Join Room'));
    await tester.pump();
    await tester.pump();

    expect(roomRepository.lastJoinedUserId, 'fake-user-id');
    expect(find.byKey(const ValueKey('waitingRoom')), findsOneWidget);
    expect(navigatedWithArgs?.room.code, '482913');
    expect(navigatedWithArgs?.currentUserId, 'fake-user-id');
  });

  testWidgets('shows a not-found message and does not navigate when no room matches the code', (tester) async {
    roomRepository.findOpenRoomByCodeResult = (_) => const Result.failure(NotFoundFailure('no such room'));

    await tester.pumpWidget(harness());
    await tester.pump();

    await tester.enterText(find.byType(TextField).first, '482913');
    await tester.pump();
    await tester.tap(find.widgetWithText(PrimaryActionButton, 'Join Room'));
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('Couldn\'t find that'), findsOneWidget);
    expect(find.byKey(const ValueKey('waitingRoom')), findsNothing);
  });

  testWidgets('shows the join failure message and does not navigate when joining fails', (tester) async {
    roomRepository.joinRoomResult = ({required roomId, required userId}) =>
        const Result.failure(UnexpectedFailure('boom'));

    await tester.pumpWidget(harness());
    await tester.pump();

    await tester.enterText(find.byType(TextField).first, '482913');
    await tester.pump();
    await tester.tap(find.widgetWithText(PrimaryActionButton, 'Join Room'));
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('Something went wrong'), findsOneWidget);
    expect(find.byKey(const ValueKey('waitingRoom')), findsNothing);
  });
}
