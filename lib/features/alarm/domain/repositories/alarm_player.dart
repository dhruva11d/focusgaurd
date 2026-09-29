/// Makes noise/vibration until told to stop.
///
/// Deliberately the only two operations that exist — spec §14: "Do not
/// tightly couple sensor logic directly to audio playback." Nothing above
/// this interface (in particular `FocusSessionCubit`) ever calls it;
/// `AlarmCubit` is the sole caller, reacting to session-state changes it
/// observes, not being told about them imperatively.
abstract class AlarmPlayer {
  void start();
  void stop();
}
