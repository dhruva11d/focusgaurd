import 'dart:async';

import 'package:untitled5/core/error/result.dart';
import 'package:untitled5/features/call_state/domain/entities/call_state.dart';
import 'package:untitled5/features/call_state/domain/repositories/call_state_repository.dart';

/// Test double for [CallStateRepository] with a controllable stream,
/// shared by every test that needs to script call-state changes without
/// a real device/telephony permission.
class FakeCallStateRepository implements CallStateRepository {
  final controller = StreamController<Result<CallState>>.broadcast();

  @override
  Stream<Result<CallState>> get callState => controller.stream;

  Future<void> dispose() => controller.close();
}
