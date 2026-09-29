/// Where a focus session is in its lifecycle (spec §7).
///
/// Deliberately smaller than spec §7's full list — call-exempt /
/// recovering-after-call belong to Phase 7 (call exemption), which
/// doesn't exist yet. [FocusSessionStatus] covers placement → arm →
/// active → violation → end. Phase 7 will extend this enum, not replace
/// it.
enum FocusSessionStatus {
  /// No session exists yet, or the previous one ended.
  idle,

  /// "Place your phone face-down" is showing; watching for a confirmed
  /// face-down, stable [PhysicalState] reading.
  waitingForPlacement,

  /// Face-down was just confirmed from [waitingForPlacement]; formally
  /// arming (starting the timer) before transitioning to [active].
  arming,

  /// Timer running, monitoring live.
  active,

  /// Timer stopped without ending the session — reachable via
  /// [FocusSessionCubit.pause]. Distinct from [interrupted] (spec §7 lists
  /// them as separate states): this is for a hypothetical future
  /// user-initiated pause — nothing in the UI triggers it yet (spec §16's
  /// Active Focus screen doesn't list a pause action) — whereas
  /// [interrupted] is specifically the violation-triggered stop, driven by
  /// [FocusSessionCubit] itself, not the user.
  paused,

  /// A focus violation was just detected (spec §7's "waiting for phone to
  /// be returned"): timer paused, watching for a confirmed face-down
  /// reading to recover. Spec §15: "FOCUS VIOLATION → PAUSE TIMER →
  /// SHOW INTERRUPTION → USER RETURNS PHONE FACE-DOWN → ... → RESUME".
  interrupted,

  /// Face-down was just confirmed from [interrupted]; formally resuming
  /// (continuing the timer) before transitioning back to [active].
  /// Deliberately a distinct value from [arming] — both mean "about to
  /// become active", but the UI needs to know *which* screen it came
  /// from (Placement vs. Violation) to show the right transitional copy.
  resuming,

  /// Ran its full duration.
  completed,

  /// Ended early by explicit user action.
  cancelled,
}
