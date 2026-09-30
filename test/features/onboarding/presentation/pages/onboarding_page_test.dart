import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:untitled5/app/router/app_routes.dart';
import 'package:untitled5/app/theme/app_theme.dart';
import 'package:untitled5/features/onboarding/presentation/pages/onboarding_page.dart';

import '../../../settings/fake_settings_repository.dart';
import '../../../../pump_helpers.dart';

void main() {
  late FakeSettingsRepository settingsRepository;

  setUp(() {
    settingsRepository = FakeSettingsRepository();
  });

  Widget harness() {
    final router = GoRouter(
      initialLocation: AppRoutes.onboarding,
      routes: [
        GoRoute(
          path: AppRoutes.onboarding,
          name: AppRoutes.onboardingName,
          builder: (_, _) => OnboardingPage(settingsRepository: settingsRepository),
        ),
        GoRoute(
          path: AppRoutes.modeSelection,
          name: AppRoutes.modeSelectionName,
          builder: (_, _) => const Placeholder(),
        ),
      ],
    );
    return MaterialApp.router(theme: AppTheme.dark(), routerConfig: router);
  }

  testWidgets('shows the first slide initially', (tester) async {
    await tester.pumpWidget(harness());

    expect(find.text('Place your phone face-down'), findsOneWidget);
    expect(find.text('Get Started'), findsNothing);
  });

  testWidgets('Next advances through all slides to Get Started', (tester) async {
    await tester.pumpWidget(harness());

    await tester.tap(find.text('Next'));
    await pumpSettled(tester);
    expect(find.text('Pick it up, and we\'ll know'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await pumpSettled(tester);
    expect(find.text('Calls always get through'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);
  });

  testWidgets('Get Started persists hasSeenOnboarding and navigates to Mode Selection', (tester) async {
    await tester.pumpWidget(harness());

    await tester.tap(find.text('Next'));
    await pumpSettled(tester);
    await tester.tap(find.text('Next'));
    await pumpSettled(tester);

    await tester.tap(find.text('Get Started'));
    await pumpSettled(tester);

    expect(settingsRepository.storedHasSeenOnboarding, isTrue);
    expect(find.byType(Placeholder), findsOneWidget);
  });

  testWidgets('Skip persists hasSeenOnboarding and navigates to Mode Selection from any slide', (tester) async {
    await tester.pumpWidget(harness());

    await tester.tap(find.text('Skip'));
    await pumpSettled(tester);

    expect(settingsRepository.storedHasSeenOnboarding, isTrue);
    expect(find.byType(Placeholder), findsOneWidget);
  });
}
