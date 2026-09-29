import '../../../call_state/domain/entities/call_state.dart';

/// Whether the current call state exempts movement from being treated as
/// a focus violation (spec §2 — the central exception; spec §13's
/// "incoming call" and "active call" rules).
///
/// Deliberately separate from `isFocusViolation` (spec §5's `PhysicalState`
/// interpretation) rather than folded into it — `FocusSessionCubit` wraps
/// this check *around* the violation decision, exactly as Phase 5's
/// `isFocusViolation` doc comment already promised it would.
bool isCallExempt(CallState state) => state != CallState.none;
