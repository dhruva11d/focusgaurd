import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/error/user_facing_message.dart';
import '../cubit/focus_session_cubit.dart';
import '../cubit/focus_session_state.dart';

/// Redesigned ViolationView: Alerts the user that the focus session
/// has been interrupted due to phone movement.
class ViolationView extends StatelessWidget {
  const ViolationView({required this.state, super.key});

  final FocusSessionState state;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final failure = state.physicalState.failure;

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: Column(
            children: [
              const Spacer(),

              // Warning Visual Section - Plain image with increased size
              Image.asset(
                'assets/images/pickup.png',
                // Increased to 90% of screen width for maximum impact
                width: MediaQuery.of(context).size.width * 0.9,
                fit: BoxFit.contain,
              ),

              const SizedBox(height: AppSpacing.xl),

              // Warning Header
              Text(
                'Focus Interrupted!',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: palette.onSurface,
                ),
              ),

              const SizedBox(height: AppSpacing.md),

              // Specific Violation Message
              Text(
                failure != null
                    ? userFacingMessage(failure)
                    : 'Please put your phone back down to continue focusing.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: palette.onSurface,
                ),
              ),

              const SizedBox(height: AppSpacing.sm),

              // Secondary Instruction
              Text(
                'The session will resume automatically.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: palette.onSurfaceMuted,
                ),
              ),

              const Spacer(),

              // Action Section - Solid Red Button with White Text
              ElevatedButton(
                onPressed: () {
                  context.read<FocusSessionCubit>().endSession();
                  context.goNamed(AppRoutes.homeName);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: palette.violation, // Solid red background
                  foregroundColor: Colors.white,      // White text
                  elevation: 0,                       // Plain/Flat look
                  minimumSize: const Size(double.infinity, 56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text(
                  'Give Up & End Session',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }
}