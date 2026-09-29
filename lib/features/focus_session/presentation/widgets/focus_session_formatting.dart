import '../../../physical_state/domain/entities/physical_state.dart';

/// Shared display formatting for the session screens (Active Focus and
/// Violation both show a countdown and a phone-state summary).

String formatDuration(Duration duration) {
  final totalSeconds = duration.inSeconds.clamp(0, double.maxFinite.toInt());
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  final mm = minutes.toString().padLeft(2, '0');
  final ss = seconds.toString().padLeft(2, '0');
  return hours > 0 ? '$hours:$mm:$ss' : '$mm:$ss';
}

/// A short, non-raw phone-state phrase (spec §16: "Do not expose raw
/// sensor values to normal users").
String phoneStateLabel(PhysicalState state) {
  return switch (state) {
    PhysicalState.faceDown => 'Face down ✓',
    PhysicalState.faceUp => 'Face up',
    PhysicalState.moving => 'Moving',
    PhysicalState.pickupCandidate => 'Picked up',
    PhysicalState.placedDown => 'Placed down',
    PhysicalState.stable => 'Not face down',
    PhysicalState.unknown => 'Detecting…',
  };
}
