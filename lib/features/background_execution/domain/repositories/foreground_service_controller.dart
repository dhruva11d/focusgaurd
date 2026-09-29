/// Starts/stops the native foreground service that keeps the app process
/// alive while a focus session is running with the screen off or the app
/// backgrounded (spec §21/§29, Phase 8).
///
/// Android-only, fundamentally — iOS does not allow third-party apps to
/// run an indefinite foreground service the way Android does; background
/// execution there is limited to short, OS-granted windows for specific
/// purposes (audio, location, etc.), none of which fit "keep monitoring
/// motion sensors." This repository's failure mode on any platform/state
/// where it can't do its job is to fail silently *for the session* (spec
/// §31 nuance: the session keeps working in the foreground regardless —
/// this only affects background reliability, which has no dedicated UI
/// surface yet to report through) rather than throw and break session
/// start/end.
abstract class ForegroundServiceController {
  Future<void> start();
  Future<void> stop();
}
