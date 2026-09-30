import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injector.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../design/ambient_background.dart';
import '../../../../design/duration_picker.dart';
import '../../../../design/primary_action_button.dart';
import '../../../../design/section_label.dart';
import '../../../settings/domain/repositories/settings_repository.dart';
import '../cubit/focus_session_cubit.dart';

const int _fallbackDefaultMinutes = 25;

/// Duration selection (spec §16 "Session Setup"). Purely local widget
/// state — nothing here is meaningful session state until "Start Focus
/// Session" is tapped, at which point [FocusSessionCubit.startSession]
/// creates the actual session.
///
/// Pre-selects whatever duration was last used (spec §17's "default
/// duration" setting — see [SettingsRepository]'s doc comment for why
/// that's this project's reading of that requirement), loaded
/// asynchronously; [_fallbackDefaultMinutes] is shown until that resolves
/// or if nothing has been persisted yet.
///
/// [settingsRepository] defaults to the DI-registered singleton, resolved
/// once at construction — tests inject a fake here directly instead. This
/// is the same "get_it only touched at a widget-construction boundary,
/// never from inside business logic" rule the rest of this project follows
/// for Cubits (`BlocProvider(create: (_) => sl<Cubit>())`), applied to a
/// plain repository since this screen has no Cubit of its own.
class SessionSetupPage extends StatefulWidget {
  SessionSetupPage({super.key, SettingsRepository? settingsRepository})
    : settingsRepository = settingsRepository ?? sl<SettingsRepository>();

  final SettingsRepository settingsRepository;

  @override
  State<SessionSetupPage> createState() => _SessionSetupPageState();
}

class _SessionSetupPageState extends State<SessionSetupPage> {
  int _selectedMinutes = _fallbackDefaultMinutes;

  Duration get _duration => Duration(minutes: _selectedMinutes);

  @override
  void initState() {
    super.initState();
    _loadPersistedDefault();
  }

  Future<void> _loadPersistedDefault() async {
    final persisted = await widget.settingsRepository.getDefaultFocusDuration();
    if (persisted == null || !mounted) return;
    setState(() => _selectedMinutes = persisted.inMinutes);
  }

  @override
  Widget build(BuildContext context) {
    return AmbientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('New Focus Session')),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionLabel('Focus duration'),
                const SizedBox(height: AppSpacing.sm),
                DurationPicker(
                  initialMinutes: _selectedMinutes,
                  onChanged: (minutes) =>
                      setState(() => _selectedMinutes = minutes),
                ),
                const Spacer(),
                PrimaryActionButton(
                  label: 'Start Focus Session',
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    final duration = _duration;
                    unawaited(
                      widget.settingsRepository.setDefaultFocusDuration(
                        duration,
                      ),
                    );
                    context.read<FocusSessionCubit>().startSession(duration);
                    context.goNamed(AppRoutes.sessionName);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
