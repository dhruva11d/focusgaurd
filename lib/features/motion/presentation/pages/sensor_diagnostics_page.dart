import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/di/injector.dart';
import '../../../physical_state/domain/entities/physical_state_reading.dart';
import '../../domain/entities/vector3_sample.dart';
import '../cubit/motion_diagnostics_cubit.dart';
import '../cubit/motion_diagnostics_state.dart';

/// Developer tool (spec §27): raw sensor values, calculated magnitude, and
/// per-channel availability/staleness. Not intended for end users — reached
/// only through the debug-only entry in Settings.
class SensorDiagnosticsPage extends StatelessWidget {
  const SensorDiagnosticsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<MotionDiagnosticsCubit>(
      create: (_) => sl<MotionDiagnosticsCubit>(),
      child: Scaffold(
        appBar: AppBar(title: const Text('Sensor Diagnostics')),
        body: SafeArea(
          child: BlocBuilder<MotionDiagnosticsCubit, MotionDiagnosticsState>(
            builder: (context, state) {
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _PhysicalStateCard(reading: state.physicalState),
                  const SizedBox(height: 12),
                  _ChannelCard(
                    title: 'Accelerometer',
                    diagnostics: state.accelerometer,
                  ),
                  const SizedBox(height: 12),
                  _ChannelCard(
                    title: 'User Accelerometer',
                    diagnostics: state.userAccelerometer,
                  ),
                  const SizedBox(height: 12),
                  _ChannelCard(
                    title: 'Gyroscope',
                    diagnostics: state.gyroscope,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PhysicalStateCard extends StatelessWidget {
  const _PhysicalStateCard({required this.reading});

  final PhysicalStateReading reading;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final failure = reading.failure;

    return Card(
      color: scheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Physical State',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: scheme.onSecondaryContainer,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              reading.state.name,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: scheme.onSecondaryContainer,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (failure != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  failure.message,
                  style: TextStyle(color: scheme.error),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ChannelCard<T extends Vector3Sample> extends StatelessWidget {
  const _ChannelCard({required this.title, required this.diagnostics});

  final String title;
  final SensorChannelDiagnostics<T> diagnostics;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final failure = diagnostics.failure;
    final sample = diagnostics.latestSample;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (diagnostics.isStale)
                  Icon(Icons.circle, size: 10, color: scheme.outline)
                else
                  Icon(Icons.circle, size: 10, color: scheme.primary),
              ],
            ),
            const SizedBox(height: 8),
            if (failure != null)
              Text(failure.message, style: TextStyle(color: scheme.error))
            else if (sample == null)
              const Text('Waiting for first sample…')
            else ...[
              Text('x: ${sample.x.toStringAsFixed(3)}'),
              Text('y: ${sample.y.toStringAsFixed(3)}'),
              Text('z: ${sample.z.toStringAsFixed(3)}'),
              Text('magnitude: ${sample.magnitude.toStringAsFixed(3)}'),
              Text(
                'sample timestamp: ${sample.timestamp}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (diagnostics.isStale && sample != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Stale — no recent data',
                  style: TextStyle(
                    color: scheme.outline,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
