import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:untitled5/app/config/environment.dart';
import 'package:untitled5/app/di/injector.dart';
import 'package:untitled5/app/theme/app_theme.dart';
import 'package:untitled5/features/session_history/data/config/session_history_config.dart';
import 'package:untitled5/features/session_history/domain/entities/session_outcome.dart';
import 'package:untitled5/features/session_history/domain/entities/session_record.dart';
import 'package:untitled5/features/session_history/domain/repositories/session_history_repository.dart';
import 'package:untitled5/features/session_history/presentation/pages/session_history_page.dart';

import '../../fake_session_history_repository.dart';

/// The History list is lazy and the week chart + pills sit above the
/// all-time stats, so a tall surface keeps everything built.
void useTallSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Swaps the DI-registered (server-backed) history repository for [repository]
/// after `configureDependencies`, so seeded records are what the page reads.
void useHistory(SessionHistoryRepository repository) {
  sl.unregister<SessionHistoryRepository>();
  sl.registerLazySingleton<SessionHistoryRepository>(() => repository);
}

void main() {
  tearDown(() async {
    await sl.reset();
  });

  testWidgets('shows an empty state when no sessions have been recorded', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    configureDependencies(
      const Environment(
        flavor: BuildFlavor.dev,
        supabaseUrl: '',
        supabaseKey: '',
      ),
    );
    useHistory(FakeSessionHistoryRepository());

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.dark(), home: const SessionHistoryPage()),
    );
    // Not pumpAndSettle(): this screen sits on AmbientBackground, which
    // now drifts continuously (see its doc comment).
    await tester.pump();
    await tester.pump();

    expect(find.text('No focus sessions yet.'), findsOneWidget);
  });

  testWidgets('lists recorded sessions with the all-time stats summary', (
    tester,
  ) async {
    useTallSurface(tester);
    SharedPreferences.setMockInitialValues({});
    final seedRepository = FakeSessionHistoryRepository();
    await seedRepository.record(
      SessionRecord(
        startedAt: DateTime(2026, 1, 1, 9),
        totalDuration: const Duration(minutes: 25),
        focusedDuration: const Duration(minutes: 25),
        outcome: SessionOutcome.completed,
        violationCount: 0,
        callExemptionCount: 0,
      ),
    );
    await seedRepository.record(
      SessionRecord(
        startedAt: DateTime(2026, 1, 2, 9),
        totalDuration: const Duration(minutes: 10),
        focusedDuration: const Duration(minutes: 10),
        outcome: SessionOutcome.cancelled,
        violationCount: 2,
        callExemptionCount: 0,
      ),
    );

    configureDependencies(
      const Environment(
        flavor: BuildFlavor.dev,
        supabaseUrl: '',
        supabaseKey: '',
      ),
    );

    useHistory(seedRepository);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.dark(), home: const SessionHistoryPage()),
    );
    // Not pumpAndSettle() — same reason as the empty-state test above.
    await tester.pump();
    await tester.pump();

    expect(find.text('All time'), findsOneWidget);
    expect(find.text('35m'), findsOneWidget); // total focused duration stat
    expect(
      find.text('2'),
      findsNWidgets(2),
    ); // total sessions (2) and total violations (2)
    expect(
      find.text('2 violations'),
      findsOneWidget,
    ); // trailing badge on the interrupted session's tile
  });

  testWidgets('shows the weekly chart and stat pills, and pages back a week', (
    tester,
  ) async {
    useTallSurface(tester);
    SharedPreferences.setMockInitialValues({});
    final seedRepository = FakeSessionHistoryRepository();
    await seedRepository.record(
      SessionRecord(
        startedAt: DateTime.now(),
        totalDuration: const Duration(minutes: 30),
        focusedDuration: const Duration(minutes: 30),
        outcome: SessionOutcome.completed,
        violationCount: 0,
        callExemptionCount: 0,
      ),
    );
    await seedRepository.record(
      SessionRecord(
        startedAt: DateTime.now().subtract(const Duration(days: 7)),
        totalDuration: const Duration(minutes: 20),
        focusedDuration: const Duration(minutes: 20),
        outcome: SessionOutcome.completed,
        violationCount: 0,
        callExemptionCount: 0,
      ),
    );
    configureDependencies(
      const Environment(
        flavor: BuildFlavor.dev,
        supabaseUrl: '',
        supabaseKey: '',
      ),
    );

    useHistory(seedRepository);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.dark(), home: const SessionHistoryPage()),
    );
    await tester.pump();
    await tester.pump();

    final semantics = tester.ensureSemantics();
    // Let FadeSlideIn finish — a still-transparent subtree has no semantics.
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Focus per day'), findsOneWidget);
    // One session this week and one last week: 0% change.
    expect(find.bySemanticsLabel('Sessions 1, 0%'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Previous week'));
    await tester.pump();

    // The week before holds one session and has no earlier week to
    // compare against, so the change badge disappears.
    expect(find.bySemanticsLabel('Sessions 1'), findsOneWidget);
    expect(find.bySemanticsLabel('Sessions 1, 0%'), findsNothing);
    semantics.dispose();
  });

  testWidgets(
    'renders and scrolls at the real storage cap (SessionHistoryConfig.maxStoredRecords) without error',
    (tester) async {
      useTallSurface(tester);
      SharedPreferences.setMockInitialValues({});
      final seedRepository = FakeSessionHistoryRepository();
      for (var i = 0; i < SessionHistoryConfig.maxStoredRecords; i++) {
        await seedRepository.record(
          SessionRecord(
            startedAt: DateTime(2026, 1, 1).add(Duration(hours: i)),
            totalDuration: const Duration(minutes: 20),
            focusedDuration: const Duration(minutes: 20),
            outcome: i.isEven
                ? SessionOutcome.completed
                : SessionOutcome.cancelled,
            violationCount: i.isEven ? 0 : 1,
            callExemptionCount: 0,
          ),
        );
      }

      configureDependencies(
        const Environment(
          flavor: BuildFlavor.dev,
          supabaseUrl: '',
          supabaseKey: '',
        ),
      );

      useHistory(seedRepository);

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.dark(), home: const SessionHistoryPage()),
      );
      // pumpAndSettle() never settles under AmbientBackground's drift.
      await tester.pump();
      await tester.pump();

      // The stats card plus the most-recent tile (list is newest-first).
      expect(find.text('All time'), findsOneWidget);
      expect(find.text('20m'), findsWidgets);

      // ListView.separated only builds visible items, so this also proves
      // scrolling through the full 500-record list doesn't throw partway.
      await tester.fling(find.byType(ListView), const Offset(0, -20000), 3000);
      await tester.pump(const Duration(seconds: 1));

      expect(tester.takeException(), isNull);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
