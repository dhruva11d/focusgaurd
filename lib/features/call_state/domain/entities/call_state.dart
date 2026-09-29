/// The device's current phone-call state (spec §13).
///
/// [ringing] and [active] both exempt physical movement from focus
/// violations (spec §2's central exception) — "CALL ENDED" from §13 isn't
/// a state of its own here; it's the transition from [ringing]/[active]
/// back to [none], which callers detect by comparing consecutive readings.
enum CallState { none, ringing, active }
