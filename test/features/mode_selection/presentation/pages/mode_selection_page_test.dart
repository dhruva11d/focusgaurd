import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:untitled5/app/router/app_routes.dart';
import 'package:untitled5/app/theme/app_theme.dart';
import 'package:untitled5/features/mode_selection/domain/entities/focus_mode.dart';
import 'package:untitled5/features/mode_selection/presentation/pages/mode_selection_page.dart';

import '../../../settings/fake_settings_repository.dart';

void main() {
  late FakeSettingsRepository settingsRepository;

  setUp(() {
    settingsRepository = FakeSettingsRepository();
  });

  Widget harness() {
    final router = GoRouter(
      initialLocation: AppRoutes.modeSelection,
      routes: [
        GoRoute(
          path: AppRoutes.modeSelection,
          name: AppRoutes.modeSelectionName,
          builder: (_, _) => ModeSelectionPage(settingsRepository: settingsRepository),
        ),
        GoRoute(
          path: AppRoutes.home,
          name: AppRoutes.homeName,
          builder: (_, _) => const Placeholder(key: ValueKey('home')),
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

  testWidgets('shows both mode options', (tester) async {
    await tester.pumpWidget(harness());

    expect(find.text('Personal'), findsOneWidget);
    expect(find.text('Community'), findsOneWidget);
  });

  testWidgets('choosing Personal persists it and navigates to Home', (tester) async {
    await tester.pumpWidget(harness());

    await tester.tap(find.text('Personal'));
    await tester.pumpAndSettle();

    expect(settingsRepository.storedLastFocusMode, FocusMode.personal);
    expect(find.byKey(const ValueKey('home')), findsOneWidget);
  });

  testWidgets('choosing Community persists it and navigates to Community home', (tester) async {
    await tester.pumpWidget(harness());

    await tester.tap(find.text('Community'));
    await tester.pumpAndSettle();

    expect(settingsRepository.storedLastFocusMode, FocusMode.community);
    expect(find.byKey(const ValueKey('community')), findsOneWidget);
  });
}
