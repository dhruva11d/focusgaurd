import 'package:flutter_test/flutter_test.dart';
import 'package:untitled5/core/error/app_failure.dart';
import 'package:untitled5/core/error/result.dart';
import 'package:untitled5/features/call_state/domain/entities/call_state.dart';
import 'package:untitled5/features/community/domain/entities/community_monitor_status.dart';
import 'package:untitled5/features/community/presentation/cubit/community_focus_monitor_cubit.dart';
import 'package:untitled5/features/physical_state/domain/entities/physical_state.dart';
import 'package:untitled5/features/physical_state/domain/entities/physical_state_reading.dart';

import '../../../alarm/fake_alarm_player.dart';
import '../../../call_state/fake_call_state_repository.dart';
import '../../../physical_state/fake_physical_state_repository.dart';

void main() {
  group('CommunityFocusMonitorCubit', () {
    late FakePhysicalStateRepository physicalStateRepository;
    late FakeCallStateRepository callStateRepository;
    late FakeAlarmPlayer alarmPlayer;
    late CommunityFocusMonitorCubit cubit;

    setUp(() {
      physicalStateRepository = FakePhysicalStateRepository();
      callStateRepository = FakeCallStateRepository();
      alarmPlayer = FakeAlarmPlayer();
      cubit = CommunityFocusMonitorCubit(physicalStateRepository, callStateRepository, alarmPlayer);
    });

    tearDown(() async {
      await cubit.close();
      await physicalStateRepository.dispose();
      await callStateRepository.dispose();
    });

    test('starts monitoring immediately — waitingForPlacement with no alarm playing', () {
      expect(cubit.state.status, CommunityMonitorStatus.waitingForPlacement);
      expect(alarmPlayer.isPlaying, isFalse);
    });

    test('a faceDown reading while waiting for placement arms into secured', () async {
      physicalStateRepository.controller.add(
        const PhysicalStateReading(state: PhysicalState.faceDown),
      );
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.status, CommunityMonitorStatus.secured);
    });

    test('a non-faceDown reading while waiting for placement does not arm', () async {
      physicalStateRepository.controller.add(
        const PhysicalStateReading(state: PhysicalState.stable),
      );
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.status, CommunityMonitorStatus.waitingForPlacement);
      expect(cubit.state.physicalState.state, PhysicalState.stable);
    });

    test('a pickup while secured triggers a violation and starts the alarm', () async {
      physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
      await Future<void>.delayed(Duration.zero);

      physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.pickupCandidate));
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.status, CommunityMonitorStatus.violation);
      expect(cubit.state.violationCount, 1);
      expect(alarmPlayer.isPlaying, isTrue);
    });

    test('a faceUp reading while secured also triggers a violation (fast flip)', () async {
      physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
      await Future<void>.delayed(Duration.zero);

      physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.faceUp));
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.status, CommunityMonitorStatus.violation);
    });

    test('a pickup while a call is active is exempt — no violation, no alarm', () async {
      physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
      await Future<void>.delayed(Duration.zero);

      callStateRepository.controller.add(const Result.success(CallState.active));
      await Future<void>.delayed(Duration.zero);

      physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.pickupCandidate));
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.status, CommunityMonitorStatus.secured);
      expect(cubit.state.callExemptionCount, 1);
      expect(alarmPlayer.isPlaying, isFalse);
    });

    test('a pickup right after a call ends is still exempt until confirmed face-down again', () async {
      physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
      await Future<void>.delayed(Duration.zero);

      callStateRepository.controller.add(const Result.success(CallState.active));
      await Future<void>.delayed(Duration.zero);
      callStateRepository.controller.add(const Result.success(CallState.none));
      await Future<void>.delayed(Duration.zero);

      physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.pickupCandidate));
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.status, CommunityMonitorStatus.secured);
      expect(cubit.state.callExemptionCount, 1);
    });

    test('a call-state repository failure fails open — violations still detected normally', () async {
      physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
      await Future<void>.delayed(Duration.zero);

      callStateRepository.controller.add(const Result.failure(PermissionDeniedFailure('no permission')));
      await Future<void>.delayed(Duration.zero);

      physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.pickupCandidate));
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.status, CommunityMonitorStatus.violation);
    });

    test('returning face-down after a violation resumes to secured and stops the alarm', () async {
      physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
      await Future<void>.delayed(Duration.zero);
      physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.pickupCandidate));
      await Future<void>.delayed(Duration.zero);
      expect(alarmPlayer.isPlaying, isTrue);

      physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.status, CommunityMonitorStatus.secured);
      expect(alarmPlayer.isPlaying, isFalse);
    });

    test('a second, later violation increments the count again', () async {
      physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
      await Future<void>.delayed(Duration.zero);
      physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.pickupCandidate));
      await Future<void>.delayed(Duration.zero);
      physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
      await Future<void>.delayed(Duration.zero);

      physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.pickupCandidate));
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.violationCount, 2);
    });

    test('repeated qualifying readings while already in violation do not double-count', () async {
      physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
      await Future<void>.delayed(Duration.zero);
      physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.pickupCandidate));
      await Future<void>.delayed(Duration.zero);
      physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.faceUp));
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.violationCount, 1);
    });

    test('a sensor failure reading surfaces in physicalState without crashing', () async {
      const failure = CapabilityUnavailableFailure('no accelerometer');
      physicalStateRepository.controller.add(
        const PhysicalStateReading(state: PhysicalState.unknown, failure: failure),
      );
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.physicalState.failure, isA<CapabilityUnavailableFailure>());
    });

    test('close() stops a currently-playing alarm', () async {
      physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
      await Future<void>.delayed(Duration.zero);
      physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.pickupCandidate));
      await Future<void>.delayed(Duration.zero);
      expect(alarmPlayer.isPlaying, isTrue);

      await cubit.close();

      expect(alarmPlayer.isPlaying, isFalse);
    });
  });
}
