import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_palette.dart';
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
      onPressed: () => _confirmEndSession(context),
    );
  }

  Future<void> _confirmEndSession(BuildContext context) async {
    final cubit = context.read<FocusSessionCubit>();
    final palette = context.palette;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('End this session?'),
        content: const Text('Your remaining focus time will not be counted.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: const Text('Keep Going')),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text('End Session', style: TextStyle(color: palette.violation)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      HapticFeedback.mediumImpact();
      cubit.endSession();
      if (context.mounted) context.goNamed(AppRoutes.sessionName);
    }
  }
}
