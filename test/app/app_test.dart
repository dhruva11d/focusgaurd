import 'dart:ui' show SemanticsFlag;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:untitled5/app/app.dart';
import 'package:untitled5/app/config/environment.dart';
import 'package:untitled5/app/di/injector.dart';
import 'package:untitled5/features/session_history/domain/repositories/session_history_repository.dart';
import 'package:untitled5/design/floating_pill_nav.dart';
import '../features/session_history/fake_session_history_repository.dart';
import '../pump_helpers.dart';

void main() {
  setUp(() {
    // Required for the real, DI-registered SharedPreferences-backed
    // repositories (settings, session history — Phase 9) this test boots
    // through: without it, SharedPreferences.getInstance() has no
    // platform channel to answer it in a widget test.
    SharedPreferences.setMockInitialValues({});
    configureDependencies(
      const Environment(
        flavor: BuildFlavor.dev,
        supabaseUrl: '',
        supabaseKey: '',
      ),
    );
    // Server-backed history would start Supabase's timers in a widget test.
    sl.unregister<SessionHistoryRepository>();
    sl.registerLazySingleton<SessionHistoryRepository>(
      FakeSessionHistoryRepository.new,
    );
  });

  tearDown(() async {
    await sl.reset();
  });

  testWidgets('app boots to Home and navigates to Settings and back', (
    tester,
  ) async {
    await tester.pumpWidget(const FocusGuardApp());
    // Not pumpAndSettle(): Home sits on AmbientBackground, which now
    // drifts continuously (see its doc comment) — same "bounded pump
    // instead of pumpAndSettle" fix already used below for the placement
    // screen's indeterminate spinner.
    await tester.pump();
    await tester.pump();

    expect(find.text('FocusGuard'), findsOneWidget);
    expect(find.text('0m'), findsOneWidget);
    expect(find.text('focused'), findsOneWidget);
    expect(find.text('No sessions yet'), findsOneWidget);

    // By key, not by icon — the tab's icon is just whatever glyph best
    // fits "Settings" at the moment (Material today, maybe a vuesax
    // asset tomorrow); the key is the stable thing identifying *which
    // tab* this is, same role `bySemanticsLabel` plays in the
    // screen-reader test below.
    await tester.tap(
      find.descendant(
        of: find.byType(FloatingPillNav),
        matching: find.byKey(const ValueKey('navTab_Settings')),
      ),
    );
    await pumpSettled(tester);

    // The nav tab is icon-only now (no visible label — see
    // `FloatingPillNav`'s doc comment), so only the Settings page's own
    // title shows this text.
    expect(find.text('Settings'), findsOneWidget);

    // Light mode only — no Appearance section to navigate, and the app's
    // theme is always light regardless (see `FocusGuardApp`'s doc
    // comment).
    expect(
      Theme.of(tester.element(find.text('Settings'))).brightness,
      Brightness.light,
    );
  });

  testWidgets(
    'starting a session from Home reaches the real placement screen through the real router/DI',
    (tester) async {
      await tester.pumpWidget(const FocusGuardApp());
      // Not pumpAndSettle() — same reason as the other test in this file.
      await tester.pump();
      await tester.pump();

      expect(find.text('Start Focus Session'), findsOneWidget);

      await tester.tap(find.text('Start Focus Session'));
      await pumpSettled(tester);

      expect(find.text('New Focus Session'), findsOneWidget);

      await tester.tap(find.text('Start Focus Session'));
      // Not pumpAndSettle(): the placement screen has an indeterminate
      // CircularProgressIndicator, which animates forever.
      await tester.pump();
      await tester.pump();

      expect(find.text('Place your phone face-down'), findsOneWidget);
    },
  );

  testWidgets('every bottom-nav tab is labelled for screen readers', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(const FocusGuardApp());
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    // No tab shows a visible label (icon-only — see `FloatingPillNav`'s
    // doc comment); every tab must still be announced via semantics.
    for (final label in ['Focus', 'History', 'Settings']) {
      final node = tester.getSemantics(
        find.descendant(
          of: find.byType(FloatingPillNav),
          matching: find.bySemanticsLabel(label),
        ),
      );
      expect(node.label, label);
    }
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('Focus'))
          .hasFlag(SemanticsFlag.isSelected),
      isTrue,
    );
    semantics.dispose();
  });
}
