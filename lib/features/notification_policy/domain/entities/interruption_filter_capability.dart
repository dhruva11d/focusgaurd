/// Whether this device/platform can currently manage the OS interruption
/// filter (spec §23), and if not, why.
///
/// [unavailable] covers both "the platform genuinely can't do this" (iOS —
/// no public API for a third-party app to toggle system Focus/DND, spec
/// §4's "do not create fake cross-platform abstractions") and any other
/// unexpected failure; callers don't need to distinguish those, both mean
/// "there is nothing to offer here."
enum InterruptionFilterCapability {
  unavailable,

  /// The platform supports this, but the user hasn't granted "Do Not
  /// Disturb access" yet — see [NotificationPolicyRepository.openPermissionSettings].
  permissionRequired,

  available,
}
