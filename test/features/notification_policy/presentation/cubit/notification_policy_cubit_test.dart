import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:untitled5/features/focus_session/domain/entities/focus_session_status.dart';
import 'package:untitled5/features/focus_session/presentation/cubit/focus_session_cubit.dart';
import 'package:untitled5/features/notification_policy/presentation/cubit/notification_policy_cubit.dart';
import 'package:untitled5/features/physical_state/domain/entities/physical_state.dart';
import 'package:untitled5/features/physical_state/domain/entities/physical_state_reading.dart';

import '../../../background_execution/fake_foreground_service_controller.dart';
import '../../../call_state/fake_call_state_repository.dart';
import '../../../physical_state/fake_physical_state_repository.dart';
import '../../../settings/fake_settings_repository.dart';
import '../../fake_notification_policy_repository.dart';

void main() {
  const tick = Duration(seconds: 1);

  FocusSessionCubit buildSessionCubit(FakePhysicalStateRepository repository, FakeCallStateRepository callRepository) {
    return FocusSessionCubit(repository, callRepository, FakeForegroundServiceController(), tickInterval: tick);
  }

  group('NotificationPolicyCubit', () {
    test('does nothing while the setting is disabled, even once the session becomes active', () {
      fakeAsync((async) {
        final repository = FakePhysicalStateRepository();
        final callRepository = FakeCallStateRepository();
        final sessionCubit = buildSessionCubit(repository, callRepository);
        final policyRepository = FakeNotificationPolicyRepository();
        final settingsRepository = FakeSettingsRepository()..storedNotificationSilencingEnabled = false;
        final cubit = NotificationPolicyCubit(policyRepository, settingsRepository, sessionCubit);
        addTearDown(cubit.close);
        addTearDown(sessionCubit.close);

        sessionCubit.startSession(const Duration(minutes: 1));
        repository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
        async.flushMicrotasks();

        expect(cubit.state, isFalse);
        expect(policyRepository.enableCount, 0);
      });
    });

    test('engages once the session becomes active when the setting is enabled and the capability is available', () {
      fakeAsync((async) {
        final repository = FakePhysicalStateRepository();
        final callRepository = FakeCallStateRepository();
        final sessionCubit = buildSessionCubit(repository, callRepository);
        final policyRepository = FakeNotificationPolicyRepository();
        final settingsRepository = FakeSettingsRepository()..storedNotificationSilencingEnabled = true;
        final cubit = NotificationPolicyCubit(policyRepository, settingsRepository, sessionCubit);
        addTearDown(cubit.close);
        addTearDown(sessionCubit.close);

        sessionCubit.startSession(const Duration(minutes: 1));
        repository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
        async.flushMicrotasks();

        expect(cubit.state, isTrue);
        expect(policyRepository.enableCount, 1);
      });
    });

    test('disengages when the session completes', () {
      fakeAsync((async) {
        final repository = FakePhysicalStateRepository();
        final callRepository = FakeCallStateRepository();
        final sessionCubit = buildSessionCubit(repository, callRepository);
        final policyRepository = FakeNotificationPolicyRepository();
        final settingsRepository = FakeSettingsRepository()..storedNotificationSilencingEnabled = true;
        final cubit = NotificationPolicyCubit(policyRepository, settingsRepository, sessionCubit);
        addTearDown(cubit.close);

        sessionCubit.startSession(const Duration(seconds: 2));
        repository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
        async.flushMicrotasks();
        expect(cubit.state, isTrue);

        async.elapse(const Duration(seconds: 2));
        async.flushMicrotasks();

        expect(cubit.state, isFalse);
        expect(policyRepository.disableCount, 1);
      });
    });

    test('stays engaged through an interruption — does not disengage on a mid-session violation', () {
      fakeAsync((async) {
        final repository = FakePhysicalStateRepository();
        final callRepository = FakeCallStateRepository();
        final sessionCubit = buildSessionCubit(repository, callRepository);
        final policyRepository = FakeNotificationPolicyRepository();
        final settingsRepository = FakeSettingsRepository()..storedNotificationSilencingEnabled = true;
        final cubit = NotificationPolicyCubit(policyRepository, settingsRepository, sessionCubit);
        addTearDown(cubit.close);
        addTearDown(sessionCubit.close);

        sessionCubit.startSession(const Duration(minutes: 1));
        repository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
        async.flushMicrotasks();
        expect(cubit.state, isTrue);

        repository.controller.add(const PhysicalStateReading(state: PhysicalState.pickupCandidate));
        async.flushMicrotasks();

        expect(sessionCubit.state.status, FocusSessionStatus.interrupted);
        expect(cubit.state, isTrue);
        expect(policyRepository.disableCount, 0);
      });
    });

    test('never claims to be silencing if enable() fails', () {
      fakeAsync((async) {
        final repository = FakePhysicalStateRepository();
        final callRepository = FakeCallStateRepository();
        final sessionCubit = buildSessionCubit(repository, callRepository);
        final policyRepository = FakeNotificationPolicyRepository()..enableSucceeds = false;
        final settingsRepository = FakeSettingsRepository()..storedNotificationSilencingEnabled = true;
        final cubit = NotificationPolicyCubit(policyRepository, settingsRepository, sessionCubit);
        addTearDown(cubit.close);
        addTearDown(sessionCubit.close);

        sessionCubit.startSession(const Duration(minutes: 1));
        repository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
        async.flushMicrotasks();

        expect(cubit.state, isFalse);
      });
    });

    test('close() disables a currently-engaged filter as a safety net', () {
      fakeAsync((async) {
        final repository = FakePhysicalStateRepository();
        final callRepository = FakeCallStateRepository();
        final sessionCubit = buildSessionCubit(repository, callRepository);
        final policyRepository = FakeNotificationPolicyRepository();
        final settingsRepository = FakeSettingsRepository()..storedNotificationSilencingEnabled = true;
        final cubit = NotificationPolicyCubit(policyRepository, settingsRepository, sessionCubit);
        addTearDown(sessionCubit.close);

        sessionCubit.startSession(const Duration(minutes: 1));
        repository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
        async.flushMicrotasks();
        expect(cubit.state, isTrue);

        cubit.close();
        async.flushMicrotasks();

        expect(policyRepository.disableCount, 1);
      });
    });
  });
}
