import 'package:equatable/equatable.dart';

/// Base type for all recoverable failures produced by repositories and
/// services (domain and data layers).
///
/// UI code must never assume "no exception thrown" means "operation
/// succeeded" — services that can fail (sensors, telephony, storage,
/// audio) report failure explicitly through [AppFailure] rather than
/// throwing, so callers are forced to handle the unhappy path. See
/// `Result<T>` in `result.dart` for how these are carried.
abstract class AppFailure extends Equatable {
  const AppFailure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];

  @override
  String toString() => '$runtimeType: $message';
}

/// A capability the app depends on is not available on this device/platform
/// (e.g. no accelerometer, no telephony API, no background execution).
class CapabilityUnavailableFailure extends AppFailure {
  const CapabilityUnavailableFailure(super.message);
}

/// The user denied a permission required for the requested operation.
class PermissionDeniedFailure extends AppFailure {
  const PermissionDeniedFailure(super.message);
}

/// A read/write against local storage failed.
class StorageFailure extends AppFailure {
  const StorageFailure(super.message);
}

/// Catch-all for failures that don't fit a more specific category.
/// Kept deliberately generic — prefer adding a specific subtype over
/// reusing this one when a caller needs to branch on failure type.
class UnexpectedFailure extends AppFailure {
  const UnexpectedFailure(super.message);
}

/// A lookup found nothing (e.g. no room matches the entered code) — distinct
/// from [NetworkFailure]/[UnexpectedFailure] because the caller's response
/// is different: "check what you typed," not "try again."
class NotFoundFailure extends AppFailure {
  const NotFoundFailure(super.message);
}

/// A network-backed operation (Community Mode's Supabase calls) failed to
/// even reach the server — no connectivity, timeout, DNS, etc. Distinct
/// from [UnexpectedFailure] because the caller's response is different:
/// "check your connection and retry," not "something is actually broken."
class NetworkFailure extends AppFailure {
  const NetworkFailure(super.message);
}
