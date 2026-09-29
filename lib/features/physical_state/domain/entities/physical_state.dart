/// The device's physical state, as inferred from motion sensors alone.
///
/// This is purely a physical classification — it knows nothing about focus
/// sessions, calls, or violations (spec §8: physical state and
/// session/call state are separate concepts, composed together starting in
/// Phase 5). See [PhysicalStateDetector] for the transition rules between
/// these values.
enum PhysicalState {
  /// Not enough recent data to classify — at startup, or while any of the
  /// three motion sensor channels is reporting a failure.
  unknown,

  /// At rest (no significant translation or rotation), but the resting
  /// orientation isn't confidently face-up or face-down (on its side,
  /// propped up, etc).
  stable,

  /// Translation and/or rotation exceeding noise levels, not yet
  /// classified further.
  moving,

  /// At rest with the screen facing down.
  faceDown,

  /// At rest with the screen facing up.
  faceUp,

  /// Movement following a face-down rest, with enough sustained evidence
  /// (duration + rotation + translation together) to look like the device
  /// is being handled rather than just nudged. Not a strict prerequisite
  /// for reaching [faceUp] — a fast flip can settle directly into
  /// [faceUp] without lingering here; see [PhysicalStateDetector]'s class
  /// doc for why.
  pickupCandidate,

  /// One-shot transitional event: the device just resettled face-down
  /// after having been face-down before an intervening movement. Emitted
  /// exactly once, then followed by [faceDown] on the next reading.
  placedDown,
}
