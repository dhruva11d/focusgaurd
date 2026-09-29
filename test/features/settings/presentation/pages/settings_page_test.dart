import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:untitled5/app/router/app_routes.dart';
import 'package:untitled5/app/theme/app_theme.dart';
import 'package:untitled5/app/theme/theme_cubit.dart';
import 'package:untitled5/features/notification_policy/domain/entities/interruption_filter_capability.dart';
import 'package:untitled5/features/settings/presentation/pages/settings_page.dart';

import '../../../notification_policy/fake_notification_policy_repository.dart';
import '../../fake_settings_repository.dart';

void main() {
  late FakeSettingsRepository settingsRepository;
  late FakeNotificationPolicyRepository policyRepository;

  setUp(() {
    settingsRepository = FakeSettingsRepository();
    policyRepository = FakeNotificationPolicyRepository();
  });

  Widget harness() {
    return BlocProvider<ThemeCubit>(
      create: (_) => ThemeCubit(settingsRepository),
      child: MaterialApp(
        theme: AppTheme.dark(),
        home: SettingsPage(
          settingsRepository: settingsRepository,
          notificationPolicyRepository: policyRepository,
        ),
      ),
    );
  }

  testWidgets('shows an About section describing the app', (tester) async {
    await tester.pumpWidget(harness());
    await tester.pump();

    await tester.scrollUntilVisible(find.text('About'), 300, scrollable: find.byType(Scrollable));

    expect(find.text('About'), findsOneWidget);
    expect(find.text('FocusGuard'), findsOneWidget);
  });

  testWidgets('Switch focus mode navigates to Mode Selection', (tester) async {
    final router = GoRouter(
      initialLocation: AppRoutes.settings,
      routes: [
        GoRoute(
          path: AppRoutes.settings,
          name: AppRoutes.settingsName,
          builder: (_, _) => BlocProvider<ThemeCubit>(
            create: (_) => ThemeCubit(settingsRepository),
            child: SettingsPage(settingsRepository: settingsRepository, notificationPolicyRepository: policyRepository),
          ),
        ),
        GoRoute(
          path: AppRoutes.modeSelection,
          name: AppRoutes.modeSelectionName,
          builder: (_, _) => const Placeholder(),
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(theme: AppTheme.dark(), routerConfig: router));
    await tester.pump();

    await tester.scrollUntilVisible(find.text('Switch focus mode'), 300, scrollable: find.byType(Scrollable));
    await tester.tap(find.text('Switch focus mode'));
    await tester.pumpAndSettle();

    expect(find.byType(Placeholder), findsOneWidget);
  });

  group('default duration', () {
    testWidgets('defaults to 25 min when nothing has been persisted', (tester) async {
      await tester.pumpWidget(harness());
      await tester.pump();

      final chip = tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '25 min'));
      expect(chip.selected, isTrue);
    });

    testWidgets('pre-selects a persisted preset duration', (tester) async {
      settingsRepository.storedDefaultFocusDuration = const Duration(minutes: 45);

      await tester.pumpWidget(harness());
      await tester.pump();

      final chip = tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '45 min'));
      expect(chip.selected, isTrue);
    });

    testWidgets('tapping a preset persists it immediately', (tester) async {
      await tester.pumpWidget(harness());
      await tester.pump();

      await tester.tap(find.widgetWithText(ChoiceChip, '60 min'));
      await tester.pump();

      expect(settingsRepository.storedDefaultFocusDuration, const Duration(minutes: 60));
    });

    testWidgets('selecting Custom reveals a slider', (tester) async {
      await tester.pumpWidget(harness());
      await tester.pump();

      expect(find.byType(Slider), findsNothing);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Custom'));
      await tester.pump();

      expect(find.byType(Slider), findsOneWidget);
    });
  });

  group('notification silencing', () {
    testWidgets('hidden entirely when the capability is unavailable', (tester) async {
      policyRepository.capability = InterruptionFilterCapability.unavailable;

      await tester.pumpWidget(harness());
      await tester.pump();
      await tester.pump();

      expect(find.text('Silence notifications during focus'), findsNothing);
    });

    testWidgets('shows a Grant Access prompt when permission is required', (tester) async {
      policyRepository.capability = InterruptionFilterCapability.permissionRequired;

      await tester.pumpWidget(harness());
      await tester.pump();
      await tester.pump();

      expect(find.text('Grant Access'), findsOneWidget);

      await tester.tap(find.text('Grant Access'));
      expect(policyRepository.openPermissionSettingsCount, 1);
    });

    testWidgets('shows a working toggle when available', (tester) async {
      policyRepository.capability = InterruptionFilterCapability.available;

      await tester.pumpWidget(harness());
      await tester.pump();
      await tester.pump();

      expect(find.text('Silence notifications during focus'), findsOneWidget);

      await tester.tap(find.byType(SwitchListTile));
      await tester.pump();

      expect(settingsRepository.storedNotificationSilencingEnabled, isTrue);
    });
  });
}
