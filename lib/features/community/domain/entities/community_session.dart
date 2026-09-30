import 'package:equatable/equatable.dart';

enum CommunitySessionStatus { waiting, active, completed, cancelled }

/// A shared focus period inside a room (spec Part 7/Phase 6) — distinct
/// from the room itself, which can host several of these over time.
/// Mirrors `community_sessions` (`supabase/schema.sql`).
///
/// [startTime]/[endTime] are the authoritative clock every device computes
/// its own countdown from (spec Part 13: "Server: START=10:00 END=10:45.
/// Everyone: 10:00→10:45") — no realtime sync is needed for the countdown
/// itself, just arithmetic against a fixed [endTime].
class CommunitySession extends Equatable {
  const CommunitySession({
    required this.id,
    required this.roomId,
    required this.durationSeconds,
    required this.status,
    this.startTime,
    this.endTime,
  });

  final String id;
  final String roomId;
  final int durationSeconds;
  final CommunitySessionStatus status;
  final DateTime? startTime;
  final DateTime? endTime;

  Duration get duration => Duration(seconds: durationSeconds);

  @override
  List<Object?> get props => [
    id,
    roomId,
    durationSeconds,
    status,
    startTime,
    endTime,
  ];
}
