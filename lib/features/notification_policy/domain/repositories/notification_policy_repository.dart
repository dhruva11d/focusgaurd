import '../../../../core/error/result.dart';
import '../entities/interruption_filter_capability.dart';

/// Controls the device's Do Not Disturb interruption filter while a focus
/// session runs (spec §23) — see `NotificationPolicyController` (native
/// Android) and this feature's domain doc for why this is scoped to that
/// one, device-wide mechanism rather than per-app notification control.
///
/// Android-only in practice: iOS provides no public API for a third-party
/// app to change system Focus/DND state, only to query it — so on iOS
/// [checkCapability] always resolves to [InterruptionFilterCapability.unavailable],
/// which is the honest outcome, not a workaround.
abstract class NotificationPolicyRepository {
  Future<InterruptionFilterCapability> checkCapability();

  /// Opens the OS settings screen where the user grants access — there is
  /// no programmatic grant path (spec §22).
  Future<void> openPermissionSettings();

  /// Silences non-priority interruptions and remembers the prior filter so
  /// [disable] can restore it. Fails if [checkCapability] isn't
  /// [InterruptionFilterCapability.available] — callers should check
  /// first, but this never throws either way.
  Future<Result<void>> enable();

  /// Restores whatever interruption filter was active before [enable].
  Future<Result<void>> disable();
}
