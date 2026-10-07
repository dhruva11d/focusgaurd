import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injector.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../design/ambient_background.dart';
import '../../../../design/duration_picker.dart';
import '../../../../design/hairline.dart';
import '../../../../design/section_label.dart';
import '../../../../design/vuesax_icons.dart';
import '../../../auth/domain/repositories/auth_repository.dart';
import '../../../notification_policy/domain/entities/interruption_filter_capability.dart';
import '../../../notification_policy/domain/repositories/notification_policy_repository.dart';
import '../../domain/repositories/settings_repository.dart';

const int _fallbackDefaultMinutes = 25;

/// Settings screen.
///
/// No Appearance section — the app is light mode only, with no
/// [ThemeMode] setting to offer (see `FocusGuardApp`'s doc comment).
/// "Focus" (default session duration), "Notifications", and "Mode"
/// (Personal/Community switcher) are functional; Detection/Alarm/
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
    AuthRepository? authRepository,
  }) : notificationPolicyRepository =
           notificationPolicyRepository ?? sl<NotificationPolicyRepository>(),
       settingsRepository = settingsRepository ?? sl<SettingsRepository>(),
       authRepository = authRepository ?? sl<AuthRepository>();

  final NotificationPolicyRepository notificationPolicyRepository;
  final SettingsRepository settingsRepository;
  final AuthRepository authRepository;

  Future<void> _signOut(BuildContext context) async {
    final result = await authRepository.signOut();
    if (!context.mounted) return;
    result.fold(
      (_) => context.go(AppRoutes.auth),
      (failure) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(failure.message)),
      ),
    );
  }

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete account?'),
        content: const Text(
          'Your account is disabled immediately and permanently deleted after '
          '6 hours. Rooms you host will close, and you will be removed from '
          'every room and shared session list.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final result = await authRepository.deleteAccount();
    if (!context.mounted) return;
    result.fold(
      (_) => context.go(AppRoutes.auth),
      (failure) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(failure.message)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
                leading: (color) => ImageIcon(
                  const AssetImage(VuesaxIcons.arrowSwapHorizontal),
                  size: 26,
                  color: color,
                ),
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
              const SectionLabel('Account'),
              const SizedBox(height: AppSpacing.sm),
              _SettingsRow(
                icon: Icons.logout,
                title: 'Sign out',
                subtitle: 'You will need to sign in again to use the app',
                onTap: () => _signOut(context),
              ),
              const Hairline(),
              _SettingsRow(
                icon: Icons.delete_outline,
                title: 'Delete account',
                subtitle: 'Permanently removes your account and data',
                onTap: () => _confirmDeleteAccount(context),
              ),
              const Hairline(),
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
    final palette = context.palette; // Access the app palette

    switch (_capability) {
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
            style: TextButton.styleFrom(
              // Tonal background using onSurface with low opacity
              backgroundColor: palette.onSurface.withOpacity(0.1),
              foregroundColor: palette.onSurface,
              // Pill shape to match modern UI standards
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              visualDensity: VisualDensity.compact,
            ),
            child: Text(
              'Grant Access',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: palette.onSurface,
              ),
            ),
          ),
        );
      case InterruptionFilterCapability.available:
        return _SettingsRow(
          icon: Icons.notifications_off_outlined,
          title: 'Silence notifications during focus',
          subtitle: 'Calls always still come through',
          trailing: Switch(
            value: _enabled,
            // Fixed: Changed 'primary' to 'onSurface' to match your AppPalette definition
            activeColor: palette.onSurface,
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
///
/// Standard settings-list conventions, kept inside this app's existing
/// cardless language rather than importing a different one (e.g. iOS's
/// colored icon-badge tiles, which would read as a foreign pattern next
/// to `SessionRecordTile` and everything else here): a rounded ink
/// response inset slightly from the row's own edges (not a hard-edged
/// full-bleed rectangle), a comfortable minimum touch target, and the
/// leading icon sized to actually anchor the row rather than read as a
/// small decoration next to the title.
class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    this.icon,
    this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  }) : assert(
         icon != null || leading != null,
         'Provide icon or leading',
       );

  final IconData? icon;

  /// Overrides [icon] for the one row whose best glyph isn't in Material
  /// Icons — a builder (not a prebuilt widget) so it can be tinted with
  /// the same `onSurfaceMuted` every [icon] row uses, from inside this
  /// widget's own `build` rather than guessed at the call site.
  final Widget Function(Color color)? leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  static const _rowRadius = BorderRadius.all(Radius.circular(AppRadii.md));

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: _rowRadius,
        child: ConstrainedBox(
          // A real minimum touch target (Material's own 48dp baseline),
          // not just whatever the icon + one line of text happens to
          // need — rows with no subtitle were noticeably tighter than
          // rows with one before this.
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            // Vertical only — horizontal stays flush with `SectionLabel`
            // above it (the `ListView`'s own padding already insets
            // everything from the screen edge); the rounded `InkWell`
            // still reads fine without extra inset of its own since it's
            // already contained within that margin.
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Row(
              children: [
                leading?.call(palette.onSurfaceMuted) ??
                    Icon(icon, color: palette.onSurfaceMuted, size: 26),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  trailing!,
                ] else if (onTap != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  Icon(
                    Icons.chevron_right,
                    color: palette.onSurfaceFaint,
                    size: 24,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
