import '../../../../core/error/result.dart';

/// Push notifications for session starts. Registers this device so the
/// server can reach it when a room the user belongs to starts a session.
abstract class PushRepository {
  /// Asks for notification permission (Android 13+ requires it), then stores
  /// this device's token against the signed-in account. Fails with
  /// [PermissionDeniedFailure] if the user declines.
  Future<Result<void>> registerDevice();

  /// Removes this device's token from the signed-in account. Called on sign
  /// out so the next person to use the phone doesn't inherit the old account's
  /// notifications.
  Future<Result<void>> unregisterDevice();
}
