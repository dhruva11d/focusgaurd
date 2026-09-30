import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injector.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/theme_cubit.dart';
import '../../../../design/ambient_background.dart';
import '../../../../design/duration_picker.dart';
import '../../../../design/hairline.dart';
import '../../../../design/section_label.dart';
import '../../../notification_policy/domain/entities/interruption_filter_capability.dart';
import '../../../notification_policy/domain/repositories/notification_policy_repository.dart';
import '../../domain/repositories/settings_repository.dart';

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
  SettingsPage({
    super.key,
    NotificationPolicyRepository? notificationPolicyRepository,
    SettingsRepository? settingsRepository,
  }) : notificationPolicyRepository =
           notificationPolicyRepository ?? sl<NotificationPolicyRepository>(),
       settingsRepository = settingsRepository ?? sl<SettingsRepository>();

  final NotificationPolicyRepository notificationPolicyRepository;
  final SettingsRepository settingsRepository;

  @override
  Widget build(BuildContext context) {
    final themeMode = context.watch<ThemeCubit>().state;

    return AmbientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Settings')),
        body: SafeArea(
          child: ListView(
            // Bottom clearance for MainShell's floating pill nav.
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.xl,
              AppSpacing.xl,
              88,
            ),
            children: [
              const SectionLabel('Appearance'),
              const SizedBox(height: AppSpacing.md),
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
              const SizedBox(height: AppSpacing.xl),
              const SectionLabel('Focus'),
              const SizedBox(height: AppSpacing.md),
              _DefaultDurationSection(settingsRepository: settingsRepository),
              const SizedBox(height: AppSpacing.xl),
              const SectionLabel('Notifications'),
              const SizedBox(height: AppSpacing.md),
              _NotificationSilencingSection(
                policyRepository: notificationPolicyRepository,
                settingsRepository: settingsRepository,
              ),
              const SizedBox(height: AppSpacing.xl),
              const SectionLabel('Mode'),
              const SizedBox(height: AppSpacing.sm),
              _SettingsRow(
                icon: Icons.swap_horiz_outlined,
                title: 'Switch focus mode',
                subtitle: 'Personal or Community',
                onTap: () => context.goNamed(AppRoutes.modeSelectionName),
              ),
              const Hairline(),
              if (kDebugMode) ...[
                const SizedBox(height: AppSpacing.xl),
                const SectionLabel('Developer'),
                const SizedBox(height: AppSpacing.sm),
                _SettingsRow(
                  icon: Icons.sensors_outlined,
                  title: 'Sensor Diagnostics',
                  subtitle: 'Raw accelerometer / gyroscope values',
                  onTap: () =>
                      context.pushNamed(AppRoutes.sensorDiagnosticsName),
                ),
                const Hairline(),
              ],
              const SizedBox(height: AppSpacing.xl),
              const SectionLabel('About'),
              const SizedBox(height: AppSpacing.sm),
              const _SettingsRow(
                icon: Icons.shield_outlined,
                title: 'FocusGuard',
                subtitle:
                    'Stay off your phone during a focus session — an alarm sounds if you pick it up.',
              ),
              const Hairline(),
            ],
          ),
        ),
      ),
    );
  }
}

/// The duration to pre-select on Session Setup (spec §17). Uses the same
/// [DurationPicker] Session Setup and Create Room do, but persists on
/// every change here rather than only at "Start Focus Session" — this
/// screen has no separate save step.
class _DefaultDurationSection extends StatefulWidget {
  const _DefaultDurationSection({required this.settingsRepository});

  final SettingsRepository settingsRepository;

  @override
  State<_DefaultDurationSection> createState() =>
      _DefaultDurationSectionState();
}

class _DefaultDurationSectionState extends State<_DefaultDurationSection> {
  int _selectedMinutes = _fallbackDefaultMinutes;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final persisted = await widget.settingsRepository.getDefaultFocusDuration();
    if (persisted == null || !mounted) return;
    setState(() => _selectedMinutes = persisted.inMinutes);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Default duration', style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: AppSpacing.sm),
        DurationPicker(
          initialMinutes: _selectedMinutes,
          onChanged: (minutes) {
            setState(() => _selectedMinutes = minutes);
            widget.settingsRepository.setDefaultFocusDuration(
              Duration(minutes: minutes),
            );
          },
        ),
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
  const _NotificationSilencingSection({
    required this.policyRepository,
    required this.settingsRepository,
  });

  final NotificationPolicyRepository policyRepository;
  final SettingsRepository settingsRepository;

  @override
  State<_NotificationSilencingSection> createState() =>
      _NotificationSilencingSectionState();
}

class _NotificationSilencingSectionState
    extends State<_NotificationSilencingSection>
    with WidgetsBindingObserver {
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
    final enabled = await widget.settingsRepository
        .getNotificationSilencingEnabled();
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
        return _SettingsRow(
          icon: Icons.notifications_off_outlined,
          title: 'Silence notifications during focus',
          subtitle: 'Requires Do Not Disturb access',
          trailing: TextButton(
            onPressed: () => widget.policyRepository.openPermissionSettings(),
            child: const Text('Grant Access'),
          ),
        );
      case InterruptionFilterCapability.available:
        return _SettingsRow(
          icon: Icons.notifications_off_outlined,
          title: 'Silence notifications during focus',
          subtitle: 'Calls always still come through',
          trailing: Switch(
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

/// A single cardless settings row — icon, title/subtitle, and either a
/// chevron (tappable, navigates elsewhere) or a custom [trailing] control
/// (a switch, a button). Matches `SessionRecordTile`'s "icon + text row,
/// caller supplies the `Hairline`" pattern so every list on this screen
/// reads as one consistent list language.
class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            Icon(icon, color: palette.onSurfaceMuted, size: 22),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.bodyMedium),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
            if (trailing != null)
              trailing!
            else if (onTap != null)
              Icon(Icons.chevron_right, color: palette.onSurfaceFaint),
          ],
        ),
      ),
    );
  }
}
