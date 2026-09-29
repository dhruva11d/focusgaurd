import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injector.dart';
import '../../../../app/router/app_routes.dart';
import '../../../settings/domain/repositories/settings_repository.dart';
import '../cubit/focus_session_cubit.dart';

const List<int> _presetMinutes = [15, 25, 45, 60];
const int _customSentinelMinutes = -1;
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
  bool _customSelected = false;

  Duration get _duration => Duration(minutes: _selectedMinutes);

  @override
  void initState() {
    super.initState();
    _loadPersistedDefault();
  }

  Future<void> _loadPersistedDefault() async {
    final persisted = await widget.settingsRepository.getDefaultFocusDuration();
    if (persisted == null || !mounted) return;
    setState(() {
      _selectedMinutes = persisted.inMinutes;
      _customSelected = !_presetMinutes.contains(_selectedMinutes);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New Focus Session')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Focus duration', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  for (final minutes in _presetMinutes)
                    ChoiceChip(
                      label: Text('$minutes min'),
                      selected: !_customSelected && _selectedMinutes == minutes,
                      onSelected: (_) => setState(() {
                        _customSelected = false;
                        _selectedMinutes = minutes;
                      }),
                    ),
                  ChoiceChip(
                    label: const Text('Custom'),
                    selected: _customSelected,
                    onSelected: (_) => setState(() {
                      _customSelected = true;
                      if (_presetMinutes.contains(_selectedMinutes)) {
                        _selectedMinutes = _customSentinelMinutes;
                      }
                    }),
                  ),
                ],
              ),
              if (_customSelected) ...[
                const SizedBox(height: 20),
                Text(
                  '${_selectedMinutes <= 0 ? 30 : _selectedMinutes} min',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                Slider(
                  min: 1,
                  max: 180,
                  divisions: 179,
                  value: (_selectedMinutes <= 0 ? 30 : _selectedMinutes).toDouble(),
                  onChanged: (value) => setState(() => _selectedMinutes = value.round()),
                ),
              ],
              const Spacer(),
              FilledButton(
                onPressed: () {
                  HapticFeedback.lightImpact();
                  final duration = _duration;
                  unawaited(widget.settingsRepository.setDefaultFocusDuration(duration));
                  context.read<FocusSessionCubit>().startSession(duration);
                  context.goNamed(AppRoutes.sessionName);
                },
                child: const Text('Start Focus Session'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
