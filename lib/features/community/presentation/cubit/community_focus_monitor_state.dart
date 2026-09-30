import 'package:equatable/equatable.dart';

import '../../../physical_state/domain/entities/physical_state_reading.dart';
import '../../domain/entities/community_monitor_status.dart';

class CommunityFocusMonitorState extends Equatable {
  const CommunityFocusMonitorState({
    this.status = CommunityMonitorStatus.waitingForPlacement,
    this.physicalState = const PhysicalStateReading.unknown(),
    this.violationCount = 0,
    this.callExemptionCount = 0,
  });

  final CommunityMonitorStatus status;
  final PhysicalStateReading physicalState;
  final int violationCount;
  final int callExemptionCount;

  CommunityFocusMonitorState copyWith({
    CommunityMonitorStatus? status,
    PhysicalStateReading? physicalState,
    int? violationCount,
    int? callExemptionCount,
  }) {
    return CommunityFocusMonitorState(
      status: status ?? this.status,
      physicalState: physicalState ?? this.physicalState,
      violationCount: violationCount ?? this.violationCount,
      callExemptionCount: callExemptionCount ?? this.callExemptionCount,
    );
  }

  @override
  List<Object?> get props => [
    status,
    physicalState,
    violationCount,
    callExemptionCount,
  ];
}
