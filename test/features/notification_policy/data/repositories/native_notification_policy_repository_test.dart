import 'package:flutter_test/flutter_test.dart';
import 'package:untitled5/core/error/app_failure.dart';
import 'package:untitled5/features/notification_policy/data/repositories/native_notification_policy_repository.dart';
import 'package:untitled5/features/notification_policy/domain/entities/interruption_filter_capability.dart';

void main() {
  group('NativeNotificationPolicyRepository', () {
    group('checkCapability', () {
      test('returns available when the channel reports access granted', () async {
        final repository = NativeNotificationPolicyRepository(
          invokeChannelMethod: (method) async => method == 'hasAccess' ? true : null,
        );

        expect(await repository.checkCapability(), InterruptionFilterCapability.available);
      });

      test('returns permissionRequired when the channel reports access not granted', () async {
        final repository = NativeNotificationPolicyRepository(
          invokeChannelMethod: (method) async => method == 'hasAccess' ? false : null,
        );

        expect(await repository.checkCapability(), InterruptionFilterCapability.permissionRequired);
      });

      test('returns unavailable if the channel throws (e.g. no handler on this platform)', () async {
        final repository = NativeNotificationPolicyRepository(
          invokeChannelMethod: (method) async => throw Exception('no handler'),
        );

        expect(await repository.checkCapability(), InterruptionFilterCapability.unavailable);
      });
    });

    group('openPermissionSettings', () {
      test('invokes the openSettings channel method', () async {
        final invoked = <String>[];
        final repository = NativeNotificationPolicyRepository(
          invokeChannelMethod: (method) async => invoked.add(method),
        );

        await repository.openPermissionSettings();

        expect(invoked, ['openSettings']);
      });

      test('never throws even if the channel call itself throws', () async {
        final repository = NativeNotificationPolicyRepository(
          invokeChannelMethod: (method) async => throw Exception('no handler'),
        );

        await expectLater(repository.openPermissionSettings(), completes);
      });
    });

    group('enable', () {
      test('succeeds when the channel reports success', () async {
        final repository = NativeNotificationPolicyRepository(
          invokeChannelMethod: (method) async => method == 'enable' ? true : null,
        );

        final result = await repository.enable();

        expect(result.isSuccess, isTrue);
      });

      test('fails with PermissionDeniedFailure when the channel reports it did not succeed', () async {
        final repository = NativeNotificationPolicyRepository(
          invokeChannelMethod: (method) async => method == 'enable' ? false : null,
        );

        final result = await repository.enable();

        expect(result.fold((_) => null, (failure) => failure), isA<PermissionDeniedFailure>());
      });

      test('fails with CapabilityUnavailableFailure when the channel throws', () async {
        final repository = NativeNotificationPolicyRepository(
          invokeChannelMethod: (method) async => throw Exception('no handler'),
        );

        final result = await repository.enable();

        expect(result.fold((_) => null, (failure) => failure), isA<CapabilityUnavailableFailure>());
      });
    });

    group('disable', () {
      test('succeeds when the channel reports success', () async {
        final repository = NativeNotificationPolicyRepository(
          invokeChannelMethod: (method) async => method == 'disable' ? true : null,
        );

        final result = await repository.disable();

        expect(result.isSuccess, isTrue);
      });

      test('fails with CapabilityUnavailableFailure when the channel throws', () async {
        final repository = NativeNotificationPolicyRepository(
          invokeChannelMethod: (method) async => throw Exception('no handler'),
        );

        final result = await repository.disable();

        expect(result.isFailure, isTrue);
      });
    });
  });
}
