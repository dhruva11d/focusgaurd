import 'package:untitled5/core/error/app_failure.dart';
import 'package:untitled5/core/error/result.dart';
import 'package:untitled5/features/notification_policy/domain/entities/interruption_filter_capability.dart';
import 'package:untitled5/features/notification_policy/domain/repositories/notification_policy_repository.dart';

/// Test double for [NotificationPolicyRepository] with a scriptable
/// capability and controllable enable/disable outcomes.
class FakeNotificationPolicyRepository implements NotificationPolicyRepository {
  InterruptionFilterCapability capability = InterruptionFilterCapability.available;
  bool enableSucceeds = true;
  int enableCount = 0;
  int disableCount = 0;
  int openPermissionSettingsCount = 0;

  @override
  Future<InterruptionFilterCapability> checkCapability() async => capability;

  @override
  Future<void> openPermissionSettings() async => openPermissionSettingsCount++;

  @override
  Future<Result<void>> enable() async {
    enableCount++;
    return enableSucceeds
        ? const Result.success(null)
        : const Result.failure(PermissionDeniedFailure('not granted'));
  }

  @override
  Future<Result<void>> disable() async {
    disableCount++;
    return const Result.success(null);
  }
}
