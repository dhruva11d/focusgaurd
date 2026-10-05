import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/room.dart';
import '../../domain/entities/room_participant.dart';
import '../../domain/repositories/room_repository.dart';
import '../supabase_client_provider.dart';

const _uniqueViolation = '23505';
const _maxCodeAttempts = 5;

class SupabaseRoomRepository implements RoomRepository {
  SupabaseRoomRepository(this._clientProvider, {Random? random})
    : _random = random ?? Random();

  final SupabaseClientProvider _clientProvider;
  final Random _random;

  @override
  Future<Result<Room>> createRoom({
    required String name,
    required String hostUserId,
  }) async {
    try {
      final client = await _clientProvider.client();

      Map<String, dynamic>? roomRow;
      for (
        var attempt = 0;
        attempt < _maxCodeAttempts && roomRow == null;
        attempt++
      ) {
        try {
          roomRow = await client
              .from('rooms')
              .insert({
                'code': _generateCode(),
                'name': name,
                'host_id': hostUserId,
              })
              .select()
              .single();
        } on PostgrestException catch (e) {
          if (e.code != _uniqueViolation) rethrow;
          // Code collision — try again with a fresh random code.
        }
      }
      if (roomRow == null) {
        return _fail(
          const UnexpectedFailure('Could not generate a unique room code'),
        );
      }

      // Required separately from the room insert itself — see
      // `RoomRepository.createRoom`'s doc comment on why this is two
      // writes, not one.
      await client.from('room_members').insert({
        'room_id': roomRow['id'],
        'user_id': hostUserId,
        'role': 'host',
      });

      return Result.success(_roomFromRow(roomRow));
    } on PostgrestException catch (e) {
      return _fail(
        UnexpectedFailure(
          'Could not create the room: ${e.message} (code: ${e.code})',
        ),
      );
    } catch (e) {
      return _fail(NetworkFailure('Could not reach the server: $e'));
    }
  }

  @override
  Future<Result<Room>> findOpenRoomByCode(String code) async {
    try {
      final client = await _clientProvider.client();
      // A `security definer` RPC, not a direct `select` (see
      // `supabase/schema.sql`'s Phase 12 note on `rooms`' SELECT policy):
      // a caller with no other visibility into `rooms` yet can still look
      // up *one* room by its exact code, without being able to list every
      // open room in the system.
      final row = await client
          .rpc('find_room_by_code', params: {'p_code': code})
          .maybeSingle();

      if (row == null) {
        return _fail(const NotFoundFailure('No open room with that code'));
      }
      return Result.success(_roomFromRow(row));
    } on PostgrestException catch (e) {
      return _fail(
        UnexpectedFailure(
          'Could not look up that room: ${e.message} (code: ${e.code})',
        ),
      );
    } catch (e) {
      return _fail(NetworkFailure('Could not reach the server: $e'));
    }
  }

  @override
  Future<Result<List<Room>>> listMyRooms() async {
    try {
      final client = await _clientProvider.client();
      final rows = await client
          .from('rooms')
          .select()
          .order('created_at', ascending: false);
      return Result.success([for (final row in rows) _roomFromRow(row)]);
    } on PostgrestException catch (e) {
      return _fail(
        UnexpectedFailure('Could not load your rooms: ${e.message} (code: ${e.code})'),
      );
    } catch (e) {
      return _fail(NetworkFailure('Could not reach the server: $e'));
    }
  }

  @override
  Future<Result<void>> joinRoom({
    required String roomId,
    required String userId,
  }) async {
    try {
      final client = await _clientProvider.client();
      await client.from('room_members').insert({
        'room_id': roomId,
        'user_id': userId,
        'role': 'participant',
      });
      return const Result.success(null);
    } on PostgrestException catch (e) {
      // Already a member of this room — rejoining is a harmless no-op,
      // not an error a participant should ever see.
      if (e.code == _uniqueViolation) return const Result.success(null);
      return _fail(
        UnexpectedFailure(
          'Could not join the room: ${e.message} (code: ${e.code})',
        ),
      );
    } catch (e) {
      return _fail(NetworkFailure('Could not reach the server: $e'));
    }
  }

  @override
  Future<Result<List<RoomParticipant>>> getRoster(String roomId) async {
    try {
      final client = await _clientProvider.client();
      final rows = await client
          .from('room_members')
          .select('user_id, role, joined_at, profiles(display_name)')
          .eq('room_id', roomId)
          .order('joined_at');

      return Result.success(rows.map(_participantFromRow).toList());
    } on PostgrestException catch (e) {
      return _fail(
        UnexpectedFailure(
          'Could not load the room\'s roster: ${e.message} (code: ${e.code})',
        ),
      );
    } catch (e) {
      return _fail(NetworkFailure('Could not reach the server: $e'));
    }
  }

  String _generateCode() => _random.nextInt(1000000).toString().padLeft(6, '0');

  Room _roomFromRow(Map<String, dynamic> row) => Room(
    id: row['id'] as String,
    code: row['code'] as String,
    name: row['name'] as String,
    hostId: row['host_id'] as String,
    status: row['status'] == 'closed' ? RoomStatus.closed : RoomStatus.open,
    createdAt: DateTime.parse(row['created_at'] as String),
  );

  RoomParticipant _participantFromRow(Map<String, dynamic> row) {
    final profile = row['profiles'] as Map<String, dynamic>?;
    return RoomParticipant(
      userId: row['user_id'] as String,
      displayName: (profile?['display_name'] as String?) ?? 'Unknown',
      role: row['role'] == 'host'
          ? RoomMemberRole.host
          : RoomMemberRole.participant,
      joinedAt: DateTime.parse(row['joined_at'] as String),
    );
  }

  /// [AppFailure.message] is written for developers/logs (see
  /// `userFacingMessage`'s doc comment) — this is the "logs" half of that,
  /// so the real cause is visible in `flutter logs`/logcat instead of only
  /// ever surfacing as the generic on-screen message.
  Result<T> _fail<T>(AppFailure failure) {
    debugPrint('[Community] ${failure.runtimeType}: ${failure.message}');
    return Result.failure(failure);
  }
}
