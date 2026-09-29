import '../../../../core/error/result.dart';
import '../entities/call_state.dart';

/// Live call-state observation.
///
/// Android-only capability, fundamentally — iOS provides no public API for
/// a third-party app to read whether a regular cellular call is in
/// progress (spec §4: "Do not create fake cross-platform abstractions
/// that claim functionality a platform cannot actually provide"). On any
/// platform/permission state where this isn't available, the stream
/// reports [Result.failure] rather than silently pretending "no call" —
/// callers decide how to fail safe (see `FocusSessionCubit`'s doc comment
/// on why it fails *open*, not closed, when this is unavailable).
abstract class CallStateRepository {
  Stream<Result<CallState>> get callState;
}
