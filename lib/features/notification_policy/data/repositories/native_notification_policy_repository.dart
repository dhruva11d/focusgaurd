import 'package:flutter/services.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/interruption_filter_capability.dart';
import '../../domain/repositories/notification_policy_repository.dart';

const _channel = MethodChannel('focusguard/notification_policy');

/// [NotificationPolicyRepository] backed by `NotificationPolicyController`
/// (see `android/.../NotificationPolicyController.kt`) over a
/// [MethodChannel].
///
/// On any platform/state where the channel has no handler (iOS — see this
/// feature's domain doc for why that's a real, not just unimplemented,
/// limitation) every method degrades to its honest "can't do this" outcome
/// rather than throwing.
///
/// The channel invocation is injected (defaulting to the real channel)
/// purely so this class is unit testable without a device — same
/// technique used throughout this project's other platform-backed
/// repositories.
class NativeNotificationPolicyRepository
    implements NotificationPolicyRepository {
  NativeNotificationPolicyRepository({
    Future<dynamic> Function(String method)? invokeChannelMethod,
  }) : _invoke = invokeChannelMethod ?? _channel.invokeMethod;

  final Future<dynamic> Function(String method) _invoke;

  @override
  Future<InterruptionFilterCapability> checkCapability() async {
    try {
      final granted = await _invoke('hasAccess') as bool? ?? false;
      return granted
          ? InterruptionFilterCapability.available
          : InterruptionFilterCapability.permissionRequired;
    } catch (_) {
      return InterruptionFilterCapability.unavailable;
    }
  }

  @override
  Future<void> openPermissionSettings() async {
    try {
      await _invoke('openSettings');
    } catch (_) {
      // Nothing to open on a platform without this capability at all.
    }
  }

  @override
  Future<Result<void>> enable() => _invokeToggle('enable');

  @override
  Future<Result<void>> disable() => _invokeToggle('disable');

  Future<Result<void>> _invokeToggle(String method) async {
    try {
      final succeeded = await _invoke(method) as bool? ?? false;
      if (succeeded) return const Result.success(null);
      return const Result.failure(
        PermissionDeniedFailure('Do Not Disturb access has not been granted.'),
      );
    } catch (_) {
      return const Result.failure(
        CapabilityUnavailableFailure(
          'Notification policy control is not available on this platform.',
        ),
      );
    }
  }
}
