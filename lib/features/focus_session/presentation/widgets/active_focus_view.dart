import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/error/user_facing_message.dart';
import '../../../../design/fade_slide_in.dart';
import '../../../../design/hero_card.dart';
import '../../../../design/phone_visualization.dart';
import '../cubit/focus_session_state.dart';
import 'end_session_button.dart';
import 'focus_session_formatting.dart';

/// Active Focus screen (spec §16): remaining time, active state, a
/// high-level (non-raw) phone-state summary, monitoring status, and the
/// end-session action.
///
/// The countdown is the screen's hero (spec Part 7/13: "the timer should
/// be one of the strongest visual elements in the entire application") —
/// a thin, unboxed ring around large tabular-figure digits, not a
/// generic progress-card. [PhoneVisualization] sits below it as a
/// secondary confirmation that the phone itself is secured, not a second
/// competing focal point.
class ActiveFocusView extends StatelessWidget {
  const ActiveFocusView({required this.state, super.key});

  final FocusSessionState state;

  double get _progress {
    if (state.totalDuration == Duration.zero) return 0;
    final elapsed = state.totalDuration - state.remaining;
    return (elapsed.inMilliseconds / state.totalDuration.inMilliseconds).clamp(
      0,
      1,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final monitoringFailure = state.physicalState.failure;

    // No AppBar: the design doc calls this a "dedicated focus environment"
    // that shouldn't carry navigation chrome — leaving is always through
    // the confirmed EndSessionButton/PopScope path, never a bare back arrow.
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
                    // `FadeSlideIn` is stateful and sits at a stable slot
                    // in this tree, so it plays its entrance exactly once
                    // on first build and then just renders at rest on
                    // every subsequent per-second rebuild — see its doc
                    // comment and this view's own note above about why
                    // that per-second rebuild can never carry an
                    // ongoing/repeating animation.
                    FadeSlideIn(
                      child: HeroCard(
                        padding: const EdgeInsets.all(AppSpacing.xxl),
                        child: SizedBox(
                          width: 220,
                          height: 220,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              SizedBox(
                                width: 220,
                                height: 220,
                                // Deliberately not animated: this rebuilds on every
                                // tick from FocusSessionCubit's real Timer, which
                                // runs on the wall clock even inside widget tests
                                // (only 50ms apart there, to keep tests fast). Any
                                // implicit animation whose target moves faster than
                                // it can settle never quiesces, which hangs
                                // `pumpAndSettle` — the same class of bug as the
                                // indeterminate-spinner issue hit in Phases 4/9/10.
                                child: CircularProgressIndicator(
                                  value: _progress,
                                  strokeWidth: 3,
                                  strokeCap: StrokeCap.round,
                                  backgroundColor: palette.heroBorder,
                                  valueColor: AlwaysStoppedAnimation(
                                    palette.accent,
                                  ),
                                ),
                              ),
                              Text(
                                formatDuration(state.remaining),
                                style: AppTypography.timer(
                                  palette.heroOnSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    PhoneVisualization(
                      state: PhoneVisualState.secure,
                      size: 76,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      monitoringFailure != null
                          ? 'Monitoring unavailable'
                          : 'Monitoring',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      monitoringFailure != null
                          ? userFacingMessage(monitoringFailure)
                          : phoneStateLabel(state.physicalState.state),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: monitoringFailure != null
                            ? palette.violation
                            : palette.onSurfaceMuted,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    const EndSessionButton(),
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
