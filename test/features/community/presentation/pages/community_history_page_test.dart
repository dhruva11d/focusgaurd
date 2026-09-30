import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:untitled5/app/theme/app_theme.dart';
import 'package:untitled5/core/error/app_failure.dart';
import 'package:untitled5/core/error/result.dart';
import 'package:untitled5/features/community/domain/entities/participant_session_state.dart';
import 'package:untitled5/features/community/presentation/pages/community_history_page.dart';

import '../../fake_community_session_repository.dart';

void main() {
  late FakeCommunitySessionRepository communitySessionRepository;

  setUp(() {
    communitySessionRepository = FakeCommunitySessionRepository();
  });

  Widget harness() {
    return MaterialApp(
      theme: AppTheme.dark(),
      home: CommunityHistoryPage(communitySessionRepository: communitySessionRepository),
    );
  }

  testWidgets('shows a "No community sessions yet." empty state', (tester) async {
    await tester.pumpWidget(harness());
    await tester.pump();

    expect(find.text('No community sessions yet.'), findsOneWidget);
  });

  testWidgets('lists past sessions with room name, date, duration, and status', (tester) async {
    communitySessionRepository.getMyHistoryResult = () => Result.success([
      fakeCommunityHistoryEntry(
        roomName: 'Study Room',
        joinedAt: DateTime(2026, 1, 1, 10),
        durationSeconds: 1500,
        state: ParticipantSessionState.completed,
        violationCount: 0,
      ),
      fakeCommunityHistoryEntry(
        roomName: 'Late Night Grind',
        joinedAt: DateTime(2026, 1, 2, 9),
        durationSeconds: 600,
        state: ParticipantSessionState.violation,
        violationCount: 2,
      ),
    ]);

    await tester.pumpWidget(harness());
    await tester.pump();

    expect(find.text('Study Room'), findsOneWidget);
    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('Late Night Grind'), findsOneWidget);
    expect(find.text('Phone picked up · 2'), findsOneWidget);
  });

  testWidgets('shows a friendly error message when loading fails', (tester) async {
    communitySessionRepository.getMyHistoryResult = () => const Result.failure(UnexpectedFailure('boom'));

    await tester.pumpWidget(harness());
    await tester.pump();

    expect(find.textContaining('Something went wrong'), findsOneWidget);
  });

  testWidgets('pull-to-refresh reloads the history', (tester) async {
    await tester.pumpWidget(harness());
    await tester.pump();

    communitySessionRepository.getMyHistoryResult = () => Result.success([fakeCommunityHistoryEntry(roomName: 'Refreshed Room')]);

    await tester.fling(find.byType(ListView), const Offset(0, 300), 1000);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Refreshed Room'), findsOneWidget);
  });
}
