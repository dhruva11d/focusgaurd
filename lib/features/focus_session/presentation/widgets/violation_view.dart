import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../design/phone_visualization.dart';
import '../../domain/entities/focus_session_status.dart';
import '../cubit/focus_session_state.dart';
import 'end_session_button.dart';
import 'focus_session_formatting.dart';

/// Violation screen (spec §16): that the phone was detected as picked up
/// / moved, remaining session time, an instruction to return the phone,
/// and the end-session action. The alarm (audio + vibration, Phase 6) is
/// already sounding by the time this renders — this screen is purely its
/// visible counterpart.
///
/// Visually this is the one screen allowed to raise contrast (spec Part
/// 22: "the same product entering a high-priority state," not a
/// different product) — [PhoneVisualization] takes the violation tint and
/// a one-shot scale-in, everything else stays the same restrained
/// typography-led layout as every other screen.
class ViolationView extends StatelessWidget {
  const ViolationView({required this.state, super.key});

  final FocusSessionState state;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final resuming = state.status == FocusSessionStatus.resuming;

    // No AppBar here either — the violation state is the same dedicated
    // focus environment raising urgency, not a different screen with its
    // own navigation chrome.
    return Scaffold(
      backgroundColor: Colors.transparent,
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
                    const PhoneVisualization(state: PhoneVisualState.violation),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      'Your phone was picked up',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(color: palette.violation),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      '${formatDuration(state.remaining)} left in your session',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: palette.onSurfaceMuted,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      resuming
                          ? 'Resuming…'
                          : 'Place your phone face-down to resume',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    EndSessionButton(tint: palette.violation),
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
