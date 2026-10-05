import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:untitled5/app/router/app_routes.dart';
import 'package:untitled5/app/theme/app_theme.dart';
import 'package:untitled5/core/error/result.dart';
import 'package:untitled5/features/auth/domain/entities/account.dart';
import 'package:untitled5/features/community/presentation/pages/community_home_page.dart';
import 'package:untitled5/features/mode_selection/domain/entities/focus_mode.dart';

import '../../../auth/fake_auth_repository.dart';
import '../../../settings/fake_settings_repository.dart';
import '../../fake_room_repository.dart';

void main() {
  late FakeSettingsRepository settingsRepository;
  late FakeAuthRepository authRepository;
  late FakeRoomRepository roomRepository;

  const host = Account(id: 'host-1', displayName: 'Host', role: AccountRole.host);
  const member = Account(id: 'member-1', displayName: 'Member', role: AccountRole.general);

  setUp(() {
    settingsRepository = FakeSettingsRepository();
    authRepository = FakeAuthRepository(account: host);
    roomRepository = FakeRoomRepository();
  });

  Widget harness() {
    final router = GoRouter(
      initialLocation: AppRoutes.community,
      routes: [
        GoRoute(
          path: AppRoutes.community,
          name: AppRoutes.communityName,
          builder: (_, _) => CommunityHomePage(
            settingsRepository: settingsRepository,
            authRepository: authRepository,
            roomRepository: roomRepository,
          ),
        ),
        GoRoute(
          path: AppRoutes.createRoom,
          name: AppRoutes.createRoomName,
          builder: (_, _) => const Placeholder(key: ValueKey('createRoom')),
        ),
        GoRoute(
          path: AppRoutes.joinRoom,
          name: AppRoutes.joinRoomName,
          builder: (_, _) => const Placeholder(key: ValueKey('joinRoom')),
        ),
        GoRoute(
          path: AppRoutes.home,
          name: AppRoutes.homeName,
          builder: (_, _) => const Placeholder(key: ValueKey('home')),
        ),
        GoRoute(
          path: AppRoutes.communityHistory,
          name: AppRoutes.communityHistoryName,
          builder: (_, _) => const Placeholder(key: ValueKey('communityHistory')),
        ),
      ],
    );
    return MaterialApp.router(theme: AppTheme.dark(), routerConfig: router);
  }

  testWidgets('a host sees Create a room and Join a room options', (tester) async {
    await tester.pumpWidget(harness());
    await tester.pumpAndSettle();

    expect(find.text('Create a room'), findsOneWidget);
    expect(find.text('Join a room'), findsOneWidget);
  });

  testWidgets('a general user sees Join a room but not Create a room', (tester) async {
    authRepository.account = member;
    await tester.pumpWidget(harness());
    await tester.pumpAndSettle();

    expect(find.text('Create a room'), findsNothing);
    expect(find.text('Join a room'), findsOneWidget);
  });

  testWidgets('lists the rooms the user belongs to', (tester) async {
    roomRepository.listMyRoomsResult = () => Result.success([fakeRoom(name: 'Study Crew')]);
    await tester.pumpWidget(harness());
    await tester.pumpAndSettle();

    expect(find.text('Your rooms'), findsOneWidget);
    expect(find.text('Study Crew'), findsOneWidget);
  });

  testWidgets('tapping Create a room navigates to the Create Room screen', (tester) async {
    await tester.pumpWidget(harness());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create a room'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('createRoom')), findsOneWidget);
  });

  testWidgets('tapping Join a room navigates to the Join Room screen', (tester) async {
    await tester.pumpWidget(harness());

    await tester.tap(find.text('Join a room'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('joinRoom')), findsOneWidget);
  });

  testWidgets('tapping History navigates to the Community History screen', (tester) async {
    await tester.pumpWidget(harness());

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('communityHistory')), findsOneWidget);
  });

  testWidgets('Switch to Personal persists the mode and navigates to Home', (tester) async {
    await tester.pumpWidget(harness());

    await tester.tap(find.byTooltip('Switch to Personal'));
    await tester.pumpAndSettle();

    expect(settingsRepository.storedLastFocusMode, FocusMode.personal);
    expect(find.byKey(const ValueKey('home')), findsOneWidget);
  });
}
