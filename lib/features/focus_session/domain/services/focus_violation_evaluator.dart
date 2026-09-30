import '../../../physical_state/domain/entities/physical_state.dart';

/// Whether a physical-state reading, observed while a focus session is
/// actively being monitored, constitutes a focus violation.
///
/// This is deliberately the *only* interpretation Phase 5 owns —
/// physical state → violation. Spec §8 is explicit that physical state
/// alone never automatically means violation ("PHONE = FACE-UP does not
/// automatically mean FOCUS = VIOLATION"): the surrounding context (that
/// a session is actively monitored, not e.g. waiting for placement or
/// already ended) is enforced by the caller (`FocusSessionCubit`), not by
/// this function. Call-state exemption (Phase 7's "no call exemption"
/// step in spec §11's flow) and alarm behavior (Phase 6) are explicitly
/// not this function's concern — Phase 7 wraps a call-state check around
/// this decision; it does not change this function.
///
/// [PhysicalState.pickupCandidate] and [PhysicalState.faceUp] both count:
/// the product cares about *either* the phone being picked up (handled)
/// or turned face-up, not just one specific path between them. Per
/// `PhysicalStateDetector`'s own design note, a fast flip can reach
/// faceUp without ever passing through pickupCandidate — this function
/// must not require both to have been observed.
bool isFocusViolation(PhysicalState state) {
  return state == PhysicalState.pickupCandidate ||
      state == PhysicalState.faceUp;
}
