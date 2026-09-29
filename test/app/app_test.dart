import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:untitled5/app/app.dart';
import 'package:untitled5/app/config/environment.dart';
import 'package:untitled5/app/di/injector.dart';

void main() {
  setUp(() {
    // Required for the real, DI-registered SharedPreferences-backed
    // repositories (settings, session history — Phase 9) this test boots
    // through: without it, SharedPreferences.getInstance() has no
    // platform channel to answer it in a widget test.
    SharedPreferences.setMockInitialValues({});
    configureDependencies(const Environment(flavor: BuildFlavor.dev, supabaseUrl: '', supabaseKey: ''));
  });

  tearDown(() async {
    await sl.reset();
  });

  testWidgets('app boots to Home and navigates to Settings and back', (tester) async {
    await tester.pumpWidget(const FocusGuardApp());
    await tester.pumpAndSettle();

    expect(find.text('FocusGuard'), findsOneWidget);
    expect(find.text('0m focused'), findsOneWidget);
    expect(find.text('No sessions yet'), findsOneWidget);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Appearance'), findsOneWidget);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    expect(Theme.of(tester.element(find.text('Appearance'))).brightness, Brightness.dark);
  });

  testWidgets('starting a session from Home reaches the real placement screen through the real router/DI', (
    tester,
  ) async {
    await tester.pumpWidget(const FocusGuardApp());
    await tester.pumpAndSettle();

    expect(find.text('Start Focus Session'), findsOneWidget);

    await tester.tap(find.text('Start Focus Session'));
    await tester.pumpAndSettle();

    expect(find.text('New Focus Session'), findsOneWidget);

    await tester.tap(find.text('Start Focus Session'));
    // Not pumpAndSettle(): the placement screen has an indeterminate
    // CircularProgressIndicator, which animates forever.
    await tester.pump();
    await tester.pump();

    expect(find.text('Place your phone face-down'), findsOneWidget);
  });
}
