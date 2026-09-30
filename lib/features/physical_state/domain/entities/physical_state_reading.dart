import 'package:equatable/equatable.dart';

import '../../../../core/error/app_failure.dart';
import 'physical_state.dart';

/// A single output of the physical-state detector: the classified state,
/// plus — when [state] is [PhysicalState.unknown] because a sensor is
/// unavailable rather than because we simply haven't seen enough data yet
/// — the failure that caused it, so callers (diagnostics UI, and later
/// Phase 5) can distinguish "still warming up" from "can't detect at all".
class PhysicalStateReading extends Equatable {
  const PhysicalStateReading({required this.state, this.failure});

  const PhysicalStateReading.unknown()
    : state = PhysicalState.unknown,
      failure = null;

  final PhysicalState state;
  final AppFailure? failure;

  @override
  List<Object?> get props => [state, failure];
}
