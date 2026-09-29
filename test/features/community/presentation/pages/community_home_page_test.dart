import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:untitled5/app/router/app_routes.dart';
import 'package:untitled5/app/theme/app_theme.dart';
import 'package:untitled5/features/community/presentation/pages/community_home_page.dart';
import 'package:untitled5/features/mode_selection/domain/entities/focus_mode.dart';

import '../../../settings/fake_settings_repository.dart';

void main() {
  late FakeSettingsRepository settingsRepository;

  setUp(() {
    settingsRepository = FakeSettingsRepository();
  });

  Widget harness() {
    final router = GoRouter(
      initialLocation: AppRoutes.community,
      routes: [
        GoRoute(
          path: AppRoutes.community,
          name: AppRoutes.communityName,
          builder: (_, _) => CommunityHomePage(settingsRepository: settingsRepository),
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

  testWidgets('shows Create a room and Join a room options', (tester) async {
    await tester.pumpWidget(harness());

    expect(find.text('Create a room'), findsOneWidget);
    expect(find.text('Join a room'), findsOneWidget);
  });

  testWidgets('tapping Create a room navigates to the Create Room screen', (tester) async {
    await tester.pumpWidget(harness());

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
