import 'package:equatable/equatable.dart';

import '../../../physical_state/domain/entities/physical_state_reading.dart';
import '../../domain/entities/focus_session_status.dart';

class FocusSessionState extends Equatable {
  const FocusSessionState({
    this.status = FocusSessionStatus.idle,
    this.startedAt,
    this.totalDuration = Duration.zero,
    this.remaining = Duration.zero,
    this.physicalState = const PhysicalStateReading.unknown(),
    this.violationCount = 0,
    this.callExemptionCount = 0,
  });

  final FocusSessionStatus status;

  /// When [FocusSessionCubit.startSession] was called — `null` only when
  /// no session has ever run (`status == idle`). Used by
  /// `SessionHistoryRecorder` (Phase 9) to timestamp the persisted record;
  /// a plain "when did this app-level event happen" timestamp, not the
  /// kind of sensor-elapsed-time math spec §28 warns against sourcing
  /// from `DateTime.now()`.
  final DateTime? startedAt;

  final Duration totalDuration;
  final Duration remaining;

  /// The live physical-state reading, kept for as long as the session is
  /// running (placement watching *and* active monitoring share the one
  /// subscription — see [FocusSessionCubit]). Spec §16 requires the Active
  /// Focus screen to show "phone state at a high level"; this is that data.
  final PhysicalStateReading physicalState;

  /// How many times [isFocusViolation] fired during this session. Counted
  /// once per episode (incremented only on the active → interrupted
  /// transition), not once per qualifying reading while already
  /// interrupted — spec §16 requires the Completion screen to show
  /// violations.
  final int violationCount;

  /// How many times movement that would otherwise have been a violation
  /// was excused because of call context (spec §26: "call exemptions").
  /// Counted once per qualifying reading while exempt — unlike
  /// [violationCount], there's no single "episode" to collapse repeats
  /// into here, since call exemption doesn't change [status].
  final int callExemptionCount;

  bool get isRunning =>
      status == FocusSessionStatus.waitingForPlacement ||
      status == FocusSessionStatus.arming ||
      status == FocusSessionStatus.active ||
      status == FocusSessionStatus.paused ||
      status == FocusSessionStatus.interrupted ||
      status == FocusSessionStatus.resuming;

  FocusSessionState copyWith({
    FocusSessionStatus? status,
    DateTime? startedAt,
    Duration? totalDuration,
    Duration? remaining,
    PhysicalStateReading? physicalState,
    int? violationCount,
    int? callExemptionCount,
  }) {
    return FocusSessionState(
      status: status ?? this.status,
      startedAt: startedAt ?? this.startedAt,
      totalDuration: totalDuration ?? this.totalDuration,
      remaining: remaining ?? this.remaining,
      physicalState: physicalState ?? this.physicalState,
      violationCount: violationCount ?? this.violationCount,
      callExemptionCount: callExemptionCount ?? this.callExemptionCount,
    );
  }

  @override
  List<Object?> get props => [
    status,
    startedAt,
    totalDuration,
    remaining,
    physicalState,
    violationCount,
    callExemptionCount,
  ];
}
