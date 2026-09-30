import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:untitled5/app/router/app_routes.dart';
import 'package:untitled5/app/theme/app_theme.dart';
import 'package:untitled5/core/error/app_failure.dart';
import 'package:untitled5/core/error/result.dart';
import 'package:untitled5/features/community/presentation/pages/create_room_page.dart';
import 'package:untitled5/features/community/presentation/waiting_room_args.dart';

import '../../../settings/fake_settings_repository.dart';
import '../../fake_identity_repository.dart';
import '../../fake_room_repository.dart';
import 'package:untitled5/design/primary_action_button.dart';
import '../../../../duration_picker_finders.dart';

void main() {
  late FakeIdentityRepository identityRepository;
  late FakeRoomRepository roomRepository;
  late FakeSettingsRepository settingsRepository;
  WaitingRoomArgs? navigatedWithArgs;

  setUp(() {
    identityRepository = FakeIdentityRepository();
    roomRepository = FakeRoomRepository();
    settingsRepository = FakeSettingsRepository();
    navigatedWithArgs = null;
  });

  Widget harness() {
    final router = GoRouter(
      initialLocation: AppRoutes.createRoom,
      routes: [
        GoRoute(
          path: AppRoutes.createRoom,
          name: AppRoutes.createRoomName,
          builder: (_, _) => CreateRoomPage(
            identityRepository: identityRepository,
            roomRepository: roomRepository,
            settingsRepository: settingsRepository,
          ),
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

  testWidgets('Create Room is disabled until both room name and display name are entered', (tester) async {
    await tester.pumpWidget(harness());
    await tester.pump();

    var button = tester.widget<PrimaryActionButton>(find.widgetWithText(PrimaryActionButton, 'Create Room'));
    expect(button.onPressed, isNull);

    await tester.enterText(find.byType(TextField).at(0), 'MCA Focus');
    await tester.pump();
    button = tester.widget<PrimaryActionButton>(find.widgetWithText(PrimaryActionButton, 'Create Room'));
    expect(button.onPressed, isNull);

    await tester.enterText(find.byType(TextField).at(1), 'Dhruva');
    await tester.pump();
    button = tester.widget<PrimaryActionButton>(find.widgetWithText(PrimaryActionButton, 'Create Room'));
    expect(button.onPressed, isNotNull);
  });

  testWidgets('pre-fills the display name from a previously persisted value', (tester) async {
    settingsRepository.storedCommunityDisplayName = 'Dhruva';

    await tester.pumpWidget(harness());
    await tester.pump();

    expect(find.text('Dhruva'), findsOneWidget);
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

  testWidgets('creating a room persists the display name, ensures identity, and navigates to Waiting Room', (
    tester,
  ) async {
    await tester.pumpWidget(harness());
    await tester.pump();

    await tester.enterText(find.byType(TextField).at(0), 'MCA Focus');
    await tester.enterText(find.byType(TextField).at(1), 'Dhruva');
    await tester.pump();
    await tester.tap(find.widgetWithText(PrimaryActionButton, 'Create Room'));
    await tester.pump();
    await tester.pump();

    expect(settingsRepository.storedCommunityDisplayName, 'Dhruva');
    expect(identityRepository.lastDisplayName, 'Dhruva');
    expect(roomRepository.lastCreatedRoomHostId, 'fake-user-id');
    expect(find.byKey(const ValueKey('waitingRoom')), findsOneWidget);
    expect(navigatedWithArgs?.room.name, 'MCA Focus');
    expect(navigatedWithArgs?.currentUserId, 'fake-user-id');
    expect(navigatedWithArgs?.hostDurationSeconds, isNotNull);
  });

  testWidgets('shows the identity failure message and does not navigate when sign-in fails', (tester) async {
    identityRepository.ensureIdentityResult = (_) =>
        const Result.failure(NetworkFailure('no connection'));

    await tester.pumpWidget(harness());
    await tester.pump();

    await tester.enterText(find.byType(TextField).at(0), 'MCA Focus');
    await tester.enterText(find.byType(TextField).at(1), 'Dhruva');
    await tester.pump();
    await tester.tap(find.widgetWithText(PrimaryActionButton, 'Create Room'));
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('Couldn\'t connect'), findsOneWidget);
    expect(find.byKey(const ValueKey('waitingRoom')), findsNothing);
  });

  testWidgets('shows the room-creation failure message and does not navigate when it fails', (tester) async {
    roomRepository.createRoomResult = ({required name, required hostUserId}) =>
        const Result.failure(UnexpectedFailure('boom'));

    await tester.pumpWidget(harness());
    await tester.pump();

    await tester.enterText(find.byType(TextField).at(0), 'MCA Focus');
    await tester.enterText(find.byType(TextField).at(1), 'Dhruva');
    await tester.pump();
    await tester.tap(find.widgetWithText(PrimaryActionButton, 'Create Room'));
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('Something went wrong'), findsOneWidget);
    expect(find.byKey(const ValueKey('waitingRoom')), findsNothing);
  });
}
