import 'app_failure.dart';

/// A plain-language message safe to show a normal user, for an
/// [AppFailure] surfaced on a normal (non-developer) screen.
///
/// [AppFailure.message] itself is written for developers/logs (see
/// `NotificationPolicyController`'s and the sensor repositories' doc
/// comments) — Sensor Diagnostics (spec §27, a developer tool) shows it
/// as-is deliberately, but a user-facing screen like Placement or Active
/// Focus needs wording a non-technical user can act on, not the
/// underlying platform-channel/exception text.
String userFacingMessage(AppFailure failure) {
  return switch (failure) {
    CapabilityUnavailableFailure() => 'This isn\'t available on your device.',
    PermissionDeniedFailure() =>
      'FocusGuard needs a permission you haven\'t granted yet.',
    StorageFailure() => 'Something went wrong saving your data.',
    NotFoundFailure() => 'Couldn\'t find that.',
    NetworkFailure() =>
      'Couldn\'t connect. Check your internet connection and try again.',
    UnexpectedFailure() || AppFailure() => 'Something went wrong.',
  };
}
