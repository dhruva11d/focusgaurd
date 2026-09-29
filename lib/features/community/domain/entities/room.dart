import 'package:equatable/equatable.dart';

enum RoomStatus { open, closed }

/// A persistent Community Mode room — distinct from a focus period inside
/// it (spec Part 7): a room can host several sessions over time. Mirrors
/// the `rooms` table (`supabase/schema.sql`).
class Room extends Equatable {
  const Room({
    required this.id,
    required this.code,
    required this.name,
    required this.hostId,
    required this.status,
    required this.createdAt,
  });

  final String id;

  /// The 6-digit code participants enter to join (schema-enforced format).
  final String code;
  final String name;
  final String hostId;
  final RoomStatus status;
  final DateTime createdAt;

  @override
  List<Object?> get props => [id, code, name, hostId, status, createdAt];
}
