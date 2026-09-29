import '../entities/physical_state_reading.dart';

/// Live physical-state observation, built on top of the raw motion sensors.
///
/// Broadcast and lazily driven: nothing subscribes to the underlying
/// sensors until something listens to [physicalState], and detection stops
/// as soon as the last listener cancels — this stream does not decide on
/// its own to keep running in the background (that decision belongs to
/// whatever session-lifecycle logic Phase 4/8 introduces, not to this
/// repository).
abstract class PhysicalStateRepository {
  Stream<PhysicalStateReading> get physicalState;
}
