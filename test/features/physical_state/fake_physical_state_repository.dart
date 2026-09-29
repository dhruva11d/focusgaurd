import 'dart:async';

import 'package:untitled5/features/physical_state/domain/entities/physical_state_reading.dart';
import 'package:untitled5/features/physical_state/domain/repositories/physical_state_repository.dart';

/// Test double for [PhysicalStateRepository] with a controllable stream,
/// shared by every test that needs to push scripted readings without a
/// real detector wired to real sensors.
class FakePhysicalStateRepository implements PhysicalStateRepository {
  final controller = StreamController<PhysicalStateReading>.broadcast();

  @override
  Stream<PhysicalStateReading> get physicalState => controller.stream;

  Future<void> dispose() => controller.close();
}
