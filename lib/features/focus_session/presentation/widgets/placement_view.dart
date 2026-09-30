import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/error/user_facing_message.dart';
import '../../../../design/phone_visualization.dart';
import '../../domain/entities/focus_session_status.dart';
import '../cubit/focus_session_cubit.dart';
import '../cubit/focus_session_state.dart';

/// "Place your phone face-down" (spec §16 "Placement"): shows that the app
/// is detecting orientation and waiting for stability, without exposing
/// raw sensor values (§16: "Do not expose raw sensor values to normal
/// users") — only [FocusSessionStatus] and whether a sensor failure is
/// present are shown, both already user-appropriate summaries.
class PlacementView extends StatelessWidget {
  const PlacementView({required this.state, super.key});

  final FocusSessionState state;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final failure = state.physicalState.failure;
    final arming = state.status == FocusSessionStatus.arming;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Get Ready')),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    PhoneVisualization(
                      state: arming
                          ? PhoneVisualState.stabilizing
                          : PhoneVisualState.waiting,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      'Place your phone face-down',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (failure != null)
                      Text(
                        'Can\'t detect placement: ${userFacingMessage(failure)}',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: palette.violation,
                        ),
                      )
                    else
                      Text(
                        arming ? 'Stabilizing…' : 'Waiting for placement…',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: palette.onSurfaceMuted,
                        ),
                      ),
                    const SizedBox(height: AppSpacing.xl),
                    TextButton(
                      onPressed: () {
                        context.read<FocusSessionCubit>().endSession();
                        context.goNamed(AppRoutes.homeName);
                      },
                      child: const Text('Cancel'),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
