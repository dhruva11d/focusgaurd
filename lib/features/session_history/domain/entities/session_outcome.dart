/// How a past focus session ended.
///
/// Deliberately its own small enum rather than reusing
/// `FocusSessionStatus` — history only ever cares about *terminal*
/// outcomes (a session is recorded once, when it ends), not the full
/// session-lifecycle state machine. Depending on `FocusSessionStatus`
/// wholesale would leak that machine's internal states (waitingForPlacement,
/// arming, interrupted, resuming...) into a domain that has no use for
/// them.
enum SessionOutcome { completed, cancelled }
