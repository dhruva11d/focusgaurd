/// Centralized, explainable alarm timing.
///
/// Starting estimates, not proven values (spec §9's caveat applies here
/// too) — meant to eventually be user-configurable (spec §17: "Alarm:
/// alarm sound, alarm duration, alarm behavior" is listed as a future
/// Settings section). Centralizing here now means that future Settings
/// screen has one place to point a control at, rather than a value baked
/// into the player implementation.
abstract final class AlarmConfig {
  /// How often [AssetAlarmPlayer] re-triggers vibration while the looping
  /// alarm audio plays — a second, independent channel alongside the
  /// audio, since sound alone is muted by silent/DND modes (spec §14
  /// requires "clearly audible", not just "plays a sound"). See that
  /// class's doc comment for why vibration keeps pulsing rather than
  /// firing once.
  static const Duration pulseInterval = Duration(milliseconds: 800);

  /// Safety cap: the alarm auto-stops after this long even if nobody
  /// interacts with it — spec §14: "not become impossible to dismiss".
  /// A user who is asleep, in another room, or otherwise unable to
  /// respond must not have their phone ring indefinitely.
  static const Duration maxDuration = Duration(seconds: 30);
}
