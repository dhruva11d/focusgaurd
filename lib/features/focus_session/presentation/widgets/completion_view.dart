import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../design/primary_action_button.dart';
import '../../domain/entities/focus_session_status.dart';
import '../cubit/focus_session_state.dart';

/// Completion screen (spec §16). Deliberately calm rather than celebratory
/// (spec Part 13 State 4: "no points, no badges, no unnecessary
/// celebration effects") — a single one-shot fade/scale entrance on the
/// status icon, not a phone visualization or ambient motion of its own.
class CompletionView extends StatefulWidget {
  const CompletionView({required this.state, super.key});

  final FocusSessionState state;

  @override
  State<CompletionView> createState() => _CompletionViewState();
}

class _CompletionViewState extends State<CompletionView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final completed = widget.state.status == FocusSessionStatus.completed;
    final focusedDuration = widget.state.totalDuration - widget.state.remaining;
    final tint = completed ? palette.secure : palette.onSurfaceMuted;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Session Ended')),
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
                    FadeTransition(
                      opacity: _controller,
                      child: ScaleTransition(
                        scale: Tween(begin: 0.9, end: 1.0).animate(
                          CurvedAnimation(
                            parent: _controller,
                            curve: Curves.easeOutCubic,
                          ),
                        ),
                        child: Container(
                          width: 88,
                          height: 88,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color.alphaBlend(
                              tint.withValues(alpha: 0.14),
                              palette.surface,
                            ),
                            border: Border.all(
                              color: tint.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Icon(
                            completed
                                ? Icons.check_rounded
                                : Icons.stop_rounded,
                            size: 40,
                            color: tint,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      completed ? 'Session Complete' : 'Session Ended Early',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      '${_formatMinutes(focusedDuration)} focused',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: palette.onSurfaceMuted,
                      ),
                    ),
                    if (widget.state.violationCount > 0) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        '${widget.state.violationCount} ${widget.state.violationCount == 1 ? 'violation' : 'violations'}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: palette.onSurfaceFaint,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    PrimaryActionButton(
                      label: 'Done',
                      onPressed: () => context.goNamed(AppRoutes.homeName),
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

String _formatMinutes(Duration duration) {
  final minutes = duration.inSeconds / 60;
  if (minutes < 1) return '${duration.inSeconds}s';
  return '${minutes.round()}m';
}
