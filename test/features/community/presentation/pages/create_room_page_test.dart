import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:untitled5/app/router/app_routes.dart';
import 'package:untitled5/app/theme/app_theme.dart';
import 'package:untitled5/core/error/app_failure.dart';
import 'package:untitled5/core/error/result.dart';
import 'package:untitled5/features/auth/domain/entities/account.dart';
import 'package:untitled5/features/community/presentation/pages/create_room_page.dart';
import 'package:untitled5/features/community/presentation/waiting_room_args.dart';

import '../../../auth/fake_auth_repository.dart';
import '../../fake_room_repository.dart';
import 'package:untitled5/design/primary_action_button.dart';
import '../../../../duration_picker_finders.dart';

void main() {
  late FakeAuthRepository authRepository;
  late FakeRoomRepository roomRepository;
  WaitingRoomArgs? navigatedWithArgs;

  setUp(() {
    authRepository = FakeAuthRepository(
      account: const Account(id: 'fake-user-id', displayName: 'Dhruva', role: AccountRole.host),
    );
    roomRepository = FakeRoomRepository();
    navigatedWithArgs = null;
  });

  Widget harness() {
    final router = GoRouter(
      initialLocation: AppRoutes.createRoom,
      routes: [
        GoRoute(
          path: AppRoutes.createRoom,
          name: AppRoutes.createRoomName,
          builder: (_, _) => CreateRoomPage(authRepository: authRepository, roomRepository: roomRepository),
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

  testWidgets('Create Room is disabled until a room name is entered', (tester) async {
    await tester.pumpWidget(harness());
    await tester.pump();

    var button = tester.widget<PrimaryActionButton>(find.widgetWithText(PrimaryActionButton, 'Create Room'));
    expect(button.onPressed, isNull);

    await tester.enterText(find.byType(TextField).first, 'MCA Focus');
    await tester.pump();
    button = tester.widget<PrimaryActionButton>(find.widgetWithText(PrimaryActionButton, 'Create Room'));
    expect(button.onPressed, isNotNull);
  });

  testWidgets('has no "your name" field — the display name comes from the signed-in account', (tester) async {
    await tester.pumpWidget(harness());
    await tester.pump();

    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('defaults to the 25 min preset', (tester) async {
    await tester.pumpWidget(harness());
    await tester.pump();

    expect(await isDurationChipSelected(tester, '25 min'), isTrue);
  });

  testWidgets('selecting Custom reveals a slider', (tester) async {
    await tester.pumpWidget(harness());
    await tester.pump();

    expect(find.byType(Slider), findsNothing);

    await tester.tap(find.text('Custom'));
    await tester.pump();

    expect(find.byType(Slider), findsOneWidget);
  });

  testWidgets('creating a room uses the signed-in account and navigates to Waiting Room', (tester) async {
    await tester.pumpWidget(harness());
    await tester.pump();

    await tester.enterText(find.byType(TextField).first, 'MCA Focus');
    await tester.pump();
    await tester.tap(find.widgetWithText(PrimaryActionButton, 'Create Room'));
    await tester.pump();
    await tester.pump();

    expect(roomRepository.lastCreatedRoomHostId, 'fake-user-id');
    expect(find.byKey(const ValueKey('waitingRoom')), findsOneWidget);
    expect(navigatedWithArgs?.room.name, 'MCA Focus');
    expect(navigatedWithArgs?.currentUserId, 'fake-user-id');
    expect(navigatedWithArgs?.hostDurationSeconds, isNotNull);
  });

  testWidgets('shows the room-creation failure message and does not navigate when it fails', (tester) async {
    roomRepository.createRoomResult = ({required name, required hostUserId}) =>
        const Result.failure(UnexpectedFailure('boom'));

    await tester.pumpWidget(harness());
    await tester.pump();

    await tester.enterText(find.byType(TextField).first, 'MCA Focus');
    await tester.pump();
    await tester.tap(find.widgetWithText(PrimaryActionButton, 'Create Room'));
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('Something went wrong'), findsOneWidget);
    expect(find.byKey(const ValueKey('waitingRoom')), findsNothing);
  });
}
