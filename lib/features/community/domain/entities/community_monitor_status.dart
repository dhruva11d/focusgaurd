/// A participant's local physical-monitoring status during a Community
/// session (Phase 7) — the per-device counterpart to
/// [FocusSessionStatus]'s placement/violation states, minus the
/// countdown-specific ones (`paused`, `completed`, `cancelled`, `idle`):
/// the shared session's timing is owned by the authoritative
/// `CommunitySession`, not by this monitor.
enum CommunityMonitorStatus {
  /// Hasn't placed the phone face-down yet — the shared countdown may
  /// already be running (spec Part 13: the clock doesn't wait for any one
  /// participant), but this device isn't protected yet.
  waitingForPlacement,

  /// Face-down detected, confirming stability before counting as secured
  /// — mirrors [FocusSessionStatus.arming].
  arming,

  /// Stable and actively monitored.
  secured,

  /// Meaningful movement detected while secured, not call-exempt.
  violation,

  /// Returned face-down after a violation, confirming stability again —
  /// mirrors [FocusSessionStatus.resuming].
  resuming,
}
