import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/error/user_facing_message.dart';
import '../../domain/entities/focus_session_status.dart';
import '../cubit/focus_session_cubit.dart';
import '../cubit/focus_session_state.dart';

class PlacementView extends StatelessWidget {
  const PlacementView({required this.state, super.key});

  final FocusSessionState state;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final failure = state.physicalState.failure;
    final isArming = state.status == FocusSessionStatus.arming;

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: Column(
            children: [
              const Spacer(),

              // Visual Image Section
              // Visual Image Section
              _AnimatedImageContainer(
                isArming: isArming,
                hasError: failure != null,
                child: Image.asset(
                  'assets/images/flip down.png',
                  // Increased size to 80% of screen width for better visibility
                  width: MediaQuery.of(context).size.width * 0.8,
                  height: MediaQuery.of(context).size.width * 0.8,
                  fit: BoxFit.contain,
                ),
              ),

              const SizedBox(height: AppSpacing.xxl),

              // Instructional Text
              Text(
                'Place your phone face-down',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: palette.onSurface,
                ),
              ),

              const SizedBox(height: AppSpacing.md),

              // Status/Error Message
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: _buildStatusMessage(context, failure, isArming, palette),
              ),

              const Spacer(),

              // Action Section
              TextButton(
                onPressed: () {
                  context.read<FocusSessionCubit>().endSession();
                  context.goNamed(AppRoutes.homeName);
                },
                style: TextButton.styleFrom(
                  foregroundColor: palette.onSurfaceMuted,
                ),
                child: const Text('Cancel Session'),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusMessage(
      BuildContext context,
      dynamic failure,
      bool isArming,
      AppPalette palette,
      ) {
    if (failure != null) {
      return Text(
        userFacingMessage(failure),
        key: const ValueKey('error_msg'),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          color: palette.violation,
          fontWeight: FontWeight.w500,
        ),
      );
    }

    return Text(
      isArming ? 'Hold still, stabilizing...' : 'Waiting for correct orientation',
      key: ValueKey(isArming ? 'arming_msg' : 'waiting_msg'),
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
        color: palette.onSurfaceMuted,
      ),
    );
  }
}



class _AnimatedImageContainer extends StatelessWidget {
  final Widget child;
  final bool isArming;
  final bool hasError;

  const _AnimatedImageContainer({
    required this.child,
    required this.isArming,
    required this.hasError,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      // Reduced padding to accommodate the larger image size
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: hasError
            ? palette.violation.withOpacity(0.05)
            : isArming
            ? palette.onSurface.withOpacity(0.05)
            : Colors.transparent,
      ),
      child: child,
    );
  }
}