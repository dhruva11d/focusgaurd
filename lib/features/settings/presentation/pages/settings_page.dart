import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injector.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/theme_cubit.dart';
import '../../../notification_policy/domain/entities/interruption_filter_capability.dart';
import '../../../notification_policy/domain/repositories/notification_policy_repository.dart';
import '../../domain/repositories/settings_repository.dart';

const List<int> _presetMinutes = [15, 25, 45, 60];
const int _customSentinelMinutes = -1;
const int _fallbackDefaultMinutes = 25;

/// Settings screen.
///
/// "Appearance", "Focus" (default session duration), "Notifications", and
/// "Mode" (Personal/Community switcher) are functional; Detection/Alarm/
/// Calls sections (spec §17) are introduced alongside the features they
/// configure, not stubbed out here ahead of time — e.g. alarm sound/
/// duration/behavior controls belong here once `AlarmConfig`'s values are
/// made user-configurable.
///
/// The "Developer" section is gated by [kDebugMode]: sensor diagnostics
/// (spec §27) is a development tool, not a user-facing feature, and must
/// never appear in a release build.
///
/// [notificationPolicyRepository]/[settingsRepository] default to the
/// DI-registered singletons — tests inject fakes directly instead. Same
/// "get_it only touched at a widget-construction boundary" rule as
/// `SessionSetupPage`.
class SettingsPage extends StatelessWidget {
  SettingsPage({super.key, NotificationPolicyRepository? notificationPolicyRepository, SettingsRepository? settingsRepository})
    : notificationPolicyRepository = notificationPolicyRepository ?? sl<NotificationPolicyRepository>(),
      settingsRepository = settingsRepository ?? sl<SettingsRepository>();

  final NotificationPolicyRepository notificationPolicyRepository;
  final SettingsRepository settingsRepository;

  @override
  Widget build(BuildContext context) {
    final themeMode = context.watch<ThemeCubit>().state;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('Appearance', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(value: ThemeMode.system, label: Text('System')),
                ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
              ],
              selected: {themeMode},
              onSelectionChanged: (selection) {
                context.read<ThemeCubit>().setThemeMode(selection.first);
              },
            ),
            const SizedBox(height: 32),
            Text('Focus', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            _DefaultDurationSection(settingsRepository: settingsRepository),
            const SizedBox(height: 32),
            Text('Notifications', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            _NotificationSilencingSection(
              policyRepository: notificationPolicyRepository,
              settingsRepository: settingsRepository,
            ),
            const SizedBox(height: 32),
            Text('Mode', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                leading: const Icon(Icons.swap_horiz_outlined),
                title: const Text('Switch focus mode'),
                subtitle: const Text('Personal or Community'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.goNamed(AppRoutes.modeSelectionName),
              ),
            ),
            if (kDebugMode) ...[
              const SizedBox(height: 32),
              Text('Developer', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.sensors_outlined),
                  title: const Text('Sensor Diagnostics'),
                  subtitle: const Text('Raw accelerometer / gyroscope values'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.goNamed(AppRoutes.sensorDiagnosticsName),
                ),
              ),
            ],
            const SizedBox(height: 32),
            Text('About', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            const Card(
              child: ListTile(
                leading: Icon(Icons.shield_outlined),
                title: Text('FocusGuard'),
                subtitle: Text('Stay off your phone during a focus session — an alarm sounds if you pick it up.'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The duration to pre-select on Session Setup (spec §17). Reuses Session
/// Setup's own preset-chips-plus-custom-slider UI (`_presetMinutes`,
/// `_customSentinelMinutes`) so the two controls feel like the same
/// concept in two places, but persists on every change here rather than
/// only at "Start Focus Session" — this screen has no separate save step.
class _DefaultDurationSection extends StatefulWidget {
  const _DefaultDurationSection({required this.settingsRepository});

  final SettingsRepository settingsRepository;

  @override
  State<_DefaultDurationSection> createState() => _DefaultDurationSectionState();
}

class _DefaultDurationSectionState extends State<_DefaultDurationSection> {
  int _selectedMinutes = _fallbackDefaultMinutes;
  bool _customSelected = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final persisted = await widget.settingsRepository.getDefaultFocusDuration();
    if (persisted == null || !mounted) return;
    setState(() {
      _selectedMinutes = persisted.inMinutes;
      _customSelected = !_presetMinutes.contains(_selectedMinutes);
    });
  }

  void _select(int minutes) {
    HapticFeedback.selectionClick();
    setState(() {
      _customSelected = false;
      _selectedMinutes = minutes;
    });
    widget.settingsRepository.setDefaultFocusDuration(Duration(minutes: minutes));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Default duration',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.outline),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final minutes in _presetMinutes)
              ChoiceChip(
                label: Text('$minutes min'),
                selected: !_customSelected && _selectedMinutes == minutes,
                onSelected: (_) => _select(minutes),
              ),
            ChoiceChip(
              label: const Text('Custom'),
              selected: _customSelected,
              onSelected: (_) {
                HapticFeedback.selectionClick();
                setState(() {
                  _customSelected = true;
                  if (_presetMinutes.contains(_selectedMinutes)) {
                    _selectedMinutes = _customSentinelMinutes;
                  }
                });
              },
            ),
          ],
        ),
        if (_customSelected) ...[
          const SizedBox(height: 12),
          Text(
            '${_selectedMinutes <= 0 ? 30 : _selectedMinutes} min',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Slider(
            min: 1,
            max: 180,
            divisions: 179,
            value: (_selectedMinutes <= 0 ? 30 : _selectedMinutes).toDouble(),
            onChanged: (value) => setState(() => _selectedMinutes = value.round()),
            onChangeEnd: (value) =>
                widget.settingsRepository.setDefaultFocusDuration(Duration(minutes: value.round())),
          ),
        ],
      ],
    );
  }
}

/// Do Not Disturb during focus sessions (spec §23). Shown differently
/// depending on [InterruptionFilterCapability]: hidden entirely if
/// [InterruptionFilterCapability.unavailable] (honest — no fake control
/// for a platform/state that can't do this, e.g. iOS), a "Grant Access"
/// prompt if [InterruptionFilterCapability.permissionRequired], or the
/// real toggle once [InterruptionFilterCapability.available].
class _NotificationSilencingSection extends StatefulWidget {
  const _NotificationSilencingSection({required this.policyRepository, required this.settingsRepository});

  final NotificationPolicyRepository policyRepository;
  final SettingsRepository settingsRepository;

  @override
  State<_NotificationSilencingSection> createState() => _NotificationSilencingSectionState();
}

class _NotificationSilencingSectionState extends State<_NotificationSilencingSection> with WidgetsBindingObserver {
  InterruptionFilterCapability? _capability;
  bool _enabled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The only way to grant "Do Not Disturb access" is through the OS
    // Settings app (see NotificationPolicyController's doc comment) — the
    // user leaves this screen to do it, so re-check when they come back
    // rather than leaving a stale "permission required" prompt showing.
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    final capability = await widget.policyRepository.checkCapability();
    final enabled = await widget.settingsRepository.getNotificationSilencingEnabled();
    if (!mounted) return;
    setState(() {
      _capability = capability;
      _enabled = enabled;
    });
  }

  @override
  Widget build(BuildContext context) {
    switch (_capability) {
      // Deliberately no loading spinner here — a platform-channel round
      // trip that's slow to resolve (or never resolves, e.g. an
      // unhandled channel in a test environment) must not leave an
      // indeterminate animation on screen forever. Renders identically to
      // "unavailable" until the real answer arrives, which in practice is
      // a near-instant flash, same trade-off as ThemeCubit's initial
      // ThemeMode.system flash before its persisted value loads.
      case null:
      case InterruptionFilterCapability.unavailable:
        return const SizedBox.shrink();
      case InterruptionFilterCapability.permissionRequired:
        return Card(
          child: ListTile(
            leading: const Icon(Icons.notifications_off_outlined),
            title: const Text('Silence notifications during focus'),
            subtitle: const Text('Requires Do Not Disturb access'),
            trailing: TextButton(
              onPressed: () => widget.policyRepository.openPermissionSettings(),
              child: const Text('Grant Access'),
            ),
          ),
        );
      case InterruptionFilterCapability.available:
        return Card(
          child: SwitchListTile(
            secondary: const Icon(Icons.notifications_off_outlined),
            title: const Text('Silence notifications during focus'),
            subtitle: const Text('Calls always still come through'),
            value: _enabled,
            onChanged: (value) {
              HapticFeedback.selectionClick();
              setState(() => _enabled = value);
              widget.settingsRepository.setNotificationSilencingEnabled(value);
            },
          ),
        );
    }
  }
}
