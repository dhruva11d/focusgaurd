import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../design/glass_dialog.dart';
import '../../../../design/secondary_action_button.dart';
import '../cubit/focus_session_cubit.dart';

/// "End Session" with a confirmation dialog, shared by the Active Focus
/// and Violation screens (spec §16 requires the action on both — a
/// session must always be endable, spec §3).
///
/// [tint] lets the Violation screen borrow the violation-red semantic
/// color for this button while Active Focus keeps it neutral — same
/// action, different urgency context.
class EndSessionButton extends StatelessWidget {
  const EndSessionButton({super.key, this.tint});

  final Color? tint;

  @override
  Widget build(BuildContext context) {
    return SecondaryActionButton(
      label: 'End Session',
      tint: tint,
      onPressed: () => confirmAndEndSession(context),
    );
  }
}

/// The confirm-then-end flow itself, pulled out of [EndSessionButton] so
/// [FocusSessionPage] can run the *exact same* confirmation from the
/// system back button — without this, back-button during an active
/// session would silently end it (or exit the app) with zero
/// confirmation, while this same action via the on-screen button always
/// confirms first. One action, one confirmation path, regardless of how
/// it's triggered.
Future<void> confirmAndEndSession(BuildContext context) async {
  final cubit = context.read<FocusSessionCubit>();
  final confirmed = await GlassDialog.confirm(
    context,
    title: 'End Session?',
    message:
        'Your focus session will end for you and your current progress will be recorded.',
    cancelLabel: 'Keep Going',
    confirmLabel: 'End Session',
  );
  if (confirmed) {
    HapticFeedback.mediumImpact();
    cubit.endSession();
    if (context.mounted) context.goNamed(AppRoutes.sessionName);
  }
}
