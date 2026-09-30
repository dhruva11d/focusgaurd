import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:untitled5/app/router/app_routes.dart';
import 'package:untitled5/app/theme/app_theme.dart';
import 'package:untitled5/core/error/app_failure.dart';
import 'package:untitled5/features/focus_session/domain/entities/focus_session_status.dart';
import 'package:untitled5/features/focus_session/presentation/cubit/focus_session_cubit.dart';
import 'package:untitled5/features/focus_session/presentation/pages/focus_session_page.dart';
import 'package:untitled5/features/focus_session/presentation/pages/session_setup_page.dart';
import 'package:untitled5/features/physical_state/domain/entities/physical_state.dart';
import 'package:untitled5/features/physical_state/domain/entities/physical_state_reading.dart';

import '../../../background_execution/fake_foreground_service_controller.dart';
import '../../../call_state/fake_call_state_repository.dart';
import '../../../physical_state/fake_physical_state_repository.dart';
import '../../../settings/fake_settings_repository.dart';
import '../../../../pump_helpers.dart';

/// End-to-end (widget-level) coverage of the setup → placement → active →
/// completion flow, driven by a fake [PhysicalStateRepository] since no
/// Android device/sensors are available in this environment (see Phase
/// 2/3's notes) — this is the primary verification for the UI flow itself.
///
/// Every test must leave [FocusSessionCubit] in a state with no pending
/// `Timer` (closed, or the session reached a terminal status) *before the
/// test body returns* — flutter_test's pending-timer invariant check runs
/// before `tearDown` callbacks, so a `tearDown`-only close is too late.
void main() {
  late FakePhysicalStateRepository repository;
  late FakeCallStateRepository callRepository;
  late FakeSettingsRepository settingsRepository;
  late FocusSessionCubit cubit;

  setUp(() {
    repository = FakePhysicalStateRepository();
    callRepository = FakeCallStateRepository();
    settingsRepository = FakeSettingsRepository();
    final foregroundServiceController = FakeForegroundServiceController();
    cubit = FocusSessionCubit(
      repository,
      callRepository,
      foregroundServiceController,
      tickInterval: const Duration(milliseconds: 50),
    );
  });

  tearDown(() async {
    await repository.dispose();
    await callRepository.dispose();
  });

  Widget harness({required String initialLocation, required Widget child}) {
    final router = GoRouter(
      initialLocation: initialLocation,
      routes: [
        GoRoute(
          path: AppRoutes.home,
          name: AppRoutes.homeName,
          builder: (_, _) => const Placeholder(),
        ),
        GoRoute(
          path: AppRoutes.sessionSetup,
          name: AppRoutes.sessionSetupName,
          builder: (_, _) => SessionSetupPage(settingsRepository: settingsRepository),
        ),
        GoRoute(
          path: AppRoutes.session,
          name: AppRoutes.sessionName,
          builder: (_, _) => const FocusSessionPage(),
        ),
      ],
    );
    return BlocProvider<FocusSessionCubit>.value(
      value: cubit,
      child: MaterialApp.router(theme: AppTheme.dark(), routerConfig: router),
    );
  }

  testWidgets(
    'SessionSetupPage starting a session drives the cubit into waitingForPlacement',
    (tester) async {
      await tester.pumpWidget(
        harness(
          initialLocation: AppRoutes.sessionSetup,
          child: SessionSetupPage(settingsRepository: settingsRepository),
        ),
      );

      expect(find.text('25 min'), findsOneWidget);

      await tester.tap(find.text('45 min'));
      await tester.pump();
      await tester.tap(find.text('Start Focus Session'));
      // Not pumpAndSettle(): the placement screen this navigates to has an
      // indeterminate CircularProgressIndicator, which animates forever and
      // would make pumpAndSettle time out.
      await tester.pump();
      await tester.pump();

      expect(cubit.state.status, FocusSessionStatus.waitingForPlacement);
      expect(cubit.state.totalDuration, const Duration(minutes: 45));

      await cubit.close();
    },
  );

  testWidgets(
    'FocusSessionPage shows placement instructions while waiting, then the active view once armed',
    (tester) async {
      cubit.startSession(const Duration(minutes: 25));
      await tester.pumpWidget(
        harness(
          initialLocation: AppRoutes.session,
          child: const FocusSessionPage(),
        ),
      );

      expect(find.text('Place your phone face-down'), findsOneWidget);
      expect(find.text('Waiting for placement…'), findsOneWidget);

      repository.controller.add(
        const PhysicalStateReading(state: PhysicalState.faceDown),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('Monitoring'), findsOneWidget);
      expect(find.text('25:00'), findsOneWidget);

      await cubit.close();
    },
  );

  testWidgets(
    'placement screen surfaces a sensor failure instead of spinning forever',
    (tester) async {
      cubit.startSession(const Duration(minutes: 25));
      await tester.pumpWidget(
        harness(
          initialLocation: AppRoutes.session,
          child: const FocusSessionPage(),
        ),
      );

      repository.controller.add(
        const PhysicalStateReading(
          state: PhysicalState.unknown,
          failure: CapabilityUnavailableFailure(
            'no accelerometer on this device',
          ),
        ),
      );
      await tester.pump();

      // The raw failure message ("no accelerometer on this device") is
      // developer-facing text (see `userFacingMessage`'s doc comment) — the
      // Placement screen shows a plain-language equivalent instead, not the
      // underlying platform-channel/exception string.
      expect(find.textContaining('isn\'t available on your device'), findsOneWidget);

      await cubit.close();
    },
  );

  testWidgets(
    'the countdown ticks down and reaching zero shows the completion screen',
    (tester) async {
      cubit.startSession(const Duration(milliseconds: 150));
      await tester.pumpWidget(
        harness(
          initialLocation: AppRoutes.session,
          child: const FocusSessionPage(),
        ),
      );

      repository.controller.add(
        const PhysicalStateReading(state: PhysicalState.faceDown),
      );
      await tester.pump();
      await tester.pump();

      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Session Complete'), findsOneWidget);
      // The ticker cancels itself on completion — nothing left to close.
    },
  );

  testWidgets(
    'a pickup during active monitoring shows the Violation screen, and returning face-down resumes',
    (tester) async {
      cubit.startSession(const Duration(minutes: 25));
      await tester.pumpWidget(
        harness(
          initialLocation: AppRoutes.session,
          child: const FocusSessionPage(),
        ),
      );

      repository.controller.add(
        const PhysicalStateReading(state: PhysicalState.faceDown),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('Monitoring'), findsOneWidget);

      repository.controller.add(
        const PhysicalStateReading(state: PhysicalState.pickupCandidate),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('Your phone was picked up'), findsOneWidget);
      expect(find.text('Your phone was picked up'), findsOneWidget);
      expect(find.text('Place your phone face-down to resume'), findsOneWidget);

      repository.controller.add(
        const PhysicalStateReading(state: PhysicalState.faceDown),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('Monitoring'), findsOneWidget);

      await cubit.close();
    },
  );

  testWidgets(
    'ending a session from the Violation screen shows the completion screen with a violation count',
    (tester) async {
      cubit.startSession(const Duration(minutes: 25));
      await tester.pumpWidget(
        harness(
          initialLocation: AppRoutes.session,
          child: const FocusSessionPage(),
        ),
      );

      repository.controller.add(
        const PhysicalStateReading(state: PhysicalState.faceDown),
      );
      await tester.pump();
      await tester.pump();

      repository.controller.add(
        const PhysicalStateReading(state: PhysicalState.faceUp),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('Your phone was picked up'), findsOneWidget);

      await tester.tap(find.text('End Session'));
      await pumpSettled(tester);
      await tester.tap(find.text('End Session').last);
      await pumpSettled(tester);

      expect(find.text('Session Ended Early'), findsOneWidget);
      expect(find.text('1 violation'), findsOneWidget);
    },
  );

  testWidgets(
    'ending a session from the active view shows "Session Ended Early"',
    (tester) async {
      cubit.startSession(const Duration(minutes: 25));
      await tester.pumpWidget(
        harness(
          initialLocation: AppRoutes.session,
          child: const FocusSessionPage(),
        ),
      );

      repository.controller.add(
        const PhysicalStateReading(state: PhysicalState.faceDown),
      );
      await tester.pump();
      await tester.pump();

      await tester.tap(find.text('End Session'));
      await pumpSettled(tester);
      await tester.tap(find.text('End Session').last);
      await pumpSettled(tester);

      expect(find.text('Session Ended Early'), findsOneWidget);
      // endSession() cancelled the ticker — nothing left to close.
    },
  );
}
