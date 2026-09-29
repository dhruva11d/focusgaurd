import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:untitled5/app/config/environment.dart';
import 'package:untitled5/app/di/injector.dart';
import 'package:untitled5/app/theme/app_theme.dart';
import 'package:untitled5/features/session_history/data/config/session_history_config.dart';
import 'package:untitled5/features/session_history/data/repositories/shared_preferences_session_history_repository.dart';
import 'package:untitled5/features/session_history/domain/entities/session_outcome.dart';
import 'package:untitled5/features/session_history/domain/entities/session_record.dart';
import 'package:untitled5/features/session_history/presentation/pages/session_history_page.dart';

void main() {
  tearDown(() async {
    await sl.reset();
  });

  testWidgets('shows an empty state when no sessions have been recorded', (tester) async {
    SharedPreferences.setMockInitialValues({});
    configureDependencies(const Environment(flavor: BuildFlavor.dev, supabaseUrl: '', supabaseKey: ''));

    await tester.pumpWidget(MaterialApp(theme: AppTheme.dark(), home: const SessionHistoryPage()));
    await tester.pumpAndSettle();

    expect(find.text('No sessions yet'), findsOneWidget);
  });

  testWidgets('lists recorded sessions with the all-time stats summary', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final seedRepository = SharedPreferencesSessionHistoryRepository();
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

    configureDependencies(const Environment(flavor: BuildFlavor.dev, supabaseUrl: '', supabaseKey: ''));

    await tester.pumpWidget(MaterialApp(theme: AppTheme.dark(), home: const SessionHistoryPage()));
    await tester.pumpAndSettle();

    expect(find.text('All time'), findsOneWidget);
    expect(find.text('35m'), findsOneWidget); // total focused duration stat
    expect(find.text('2'), findsNWidgets(2)); // total sessions (2) and total violations (2)
    expect(find.text('2 violations'), findsOneWidget); // trailing badge on the interrupted session's tile
  });

  testWidgets(
    'renders and scrolls at the real storage cap (SessionHistoryConfig.maxStoredRecords) without error',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final seedRepository = SharedPreferencesSessionHistoryRepository();
      for (var i = 0; i < SessionHistoryConfig.maxStoredRecords; i++) {
        await seedRepository.record(
          SessionRecord(
            startedAt: DateTime(2026, 1, 1).add(Duration(hours: i)),
            totalDuration: const Duration(minutes: 20),
            focusedDuration: const Duration(minutes: 20),
            outcome: i.isEven ? SessionOutcome.completed : SessionOutcome.cancelled,
            violationCount: i.isEven ? 0 : 1,
            callExemptionCount: 0,
          ),
        );
      }

      configureDependencies(const Environment(flavor: BuildFlavor.dev, supabaseUrl: '', supabaseKey: ''));

      await tester.pumpWidget(MaterialApp(theme: AppTheme.dark(), home: const SessionHistoryPage()));
      await tester.pumpAndSettle();

      // The stats card plus the most-recent tile (list is newest-first).
      expect(find.text('All time'), findsOneWidget);
      expect(find.text('20m'), findsWidgets);

      // ListView.separated only builds visible items, so this also proves
      // scrolling through the full 500-record list doesn't throw partway.
      await tester.fling(find.byType(ListView), const Offset(0, -20000), 3000);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
