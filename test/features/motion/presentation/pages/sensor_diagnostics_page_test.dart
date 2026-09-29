import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:untitled5/app/di/injector.dart';
import 'package:untitled5/core/error/result.dart';
import 'package:untitled5/features/motion/domain/entities/vector3_sample.dart';
import 'package:untitled5/features/motion/domain/repositories/motion_sensor_repository.dart';
import 'package:untitled5/features/motion/presentation/cubit/motion_diagnostics_cubit.dart';
import 'package:untitled5/features/motion/presentation/pages/sensor_diagnostics_page.dart';
import 'package:untitled5/features/physical_state/domain/entities/physical_state.dart';
import 'package:untitled5/features/physical_state/domain/entities/physical_state_reading.dart';
import 'package:untitled5/features/physical_state/domain/repositories/physical_state_repository.dart';

import '../../../physical_state/fake_physical_state_repository.dart';
import '../../fake_motion_sensor_repository.dart';

void main() {
  late FakeMotionSensorRepository motionRepository;
  late FakePhysicalStateRepository physicalStateRepository;

  setUp(() {
    motionRepository = FakeMotionSensorRepository();
    physicalStateRepository = FakePhysicalStateRepository();
    sl.registerLazySingleton<MotionSensorRepository>(() => motionRepository);
    sl.registerLazySingleton<PhysicalStateRepository>(() => physicalStateRepository);
    sl.registerFactory<MotionDiagnosticsCubit>(
      () => MotionDiagnosticsCubit(sl<MotionSensorRepository>(), sl<PhysicalStateRepository>()),
    );
  });

  tearDown(() async {
    await motionRepository.disposeControllers();
    await physicalStateRepository.dispose();
    await sl.reset();
  });

  testWidgets('renders one card per sensor channel with a waiting state initially', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SensorDiagnosticsPage()));
    await tester.pump();

    expect(find.text('Accelerometer'), findsOneWidget);
    expect(find.text('User Accelerometer'), findsOneWidget);
    expect(find.text('Gyroscope'), findsOneWidget);
    expect(find.text('Waiting for first sample…'), findsNWidgets(3));
    expect(find.text('Physical State'), findsOneWidget);
    expect(find.text(PhysicalState.unknown.name), findsOneWidget);
  });

  testWidgets('shows a fresh sample once the diagnostics timer flushes it', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SensorDiagnosticsPage()));

    motionRepository.accelerometerController.add(
      Result.success(AccelerometerSample(x: 1, y: 2, z: 2, timestamp: DateTime(2026))),
    );
    await tester.pump(const Duration(milliseconds: 150));

    expect(find.textContaining('magnitude: 3.000'), findsOneWidget);
  });

  testWidgets('shows the classified physical state once flushed', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SensorDiagnosticsPage()));

    physicalStateRepository.controller.add(const PhysicalStateReading(state: PhysicalState.faceDown));
    await tester.pump(const Duration(milliseconds: 150));

    expect(find.text(PhysicalState.faceDown.name), findsOneWidget);
  });
}
