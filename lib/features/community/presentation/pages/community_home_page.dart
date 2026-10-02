import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injector.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_gradients.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../design/ambient_background.dart';
import '../../../../design/fade_slide_in.dart';
import '../../../../design/glow_action_tile.dart';
import '../../../../design/hairline.dart';
import '../../../../design/vuesax_icons.dart';
import '../../../settings/domain/repositories/settings_repository.dart';
import '../../../mode_selection/domain/entities/focus_mode.dart';

/// Community Mode's home — the fork between creating and joining a room
/// (spec Part 4/37). Phase 3: pure navigation, no Supabase calls happen
/// here or on the screens it leads to yet (spec Part 45: "No live
/// synchronization yet").
///
/// [settingsRepository] defaults to the DI-registered singleton — same
/// constructor-injection-with-`sl`-fallback pattern used throughout this
/// project.
class CommunityHomePage extends StatelessWidget {
  CommunityHomePage({super.key, SettingsRepository? settingsRepository})
    : settingsRepository = settingsRepository ?? sl<SettingsRepository>();

  final SettingsRepository settingsRepository;

  Future<void> _switchToPersonal(BuildContext context) async {
    await settingsRepository.setLastFocusMode(FocusMode.personal);
    if (!context.mounted) return;
    context.goNamed(AppRoutes.homeName);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return AmbientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Community'),
          actions: [
            IconButton(
              icon: const Icon(Icons.person_outline),
              tooltip: 'Switch to Personal',
              onPressed: () => _switchToPersonal(context),
            ),
          ],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FadeSlideIn(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Focus together.',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Share a room, stay accountable.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: palette.onSurfaceMuted,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      // Create > Join > History is a hierarchy, not three
                      // equal choices (doc §25.20-21: "they don't need
                      // equal visual weight... avoid three giant cards").
                      // Only the primary action gets the glowing tile
                      // treatment; Join and History are quieter rows below
                      // it.
                      GlowActionTile(
                        icon: Icons.add_circle_outline,
                        title: 'Create a room',
                        subtitle: 'Start a shared focus session.',
                        gradientColors: AppGradients.accent,
                        onTap: () =>
                            context.pushNamed(AppRoutes.createRoomName),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                _QuietActionRow(
                  icon: Icons.qr_code_2_outlined,
                  title: 'Join a room',
                  subtitle: 'Enter a room with a 6-digit code.',
                  onTap: () => context.pushNamed(AppRoutes.joinRoomName),
                ),
                const Hairline(),
                _QuietActionRow(
                  leading: (color) => ImageIcon(
                    const AssetImage(VuesaxIcons.clock),
                    size: 22,
                    color: color,
                  ),
                  title: 'History',
                  subtitle: 'Your past community sessions.',
                  onTap: () =>
                      context.pushNamed(AppRoutes.communityHistoryName),
                ),
                const Hairline(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A secondary action, deliberately plainer than [GlowActionTile] — icon +
/// title/subtitle + chevron, no glass surface or glow of its own. Keeps
/// "Join a room" and "History" from competing visually with "Create a
/// room" for attention on this screen.
class _QuietActionRow extends StatelessWidget {
  const _QuietActionRow({
    this.icon,
    this.leading,
    required this.title,
    required this.subtitle,
    required this.onTap,
  }) : assert(icon != null || leading != null, 'Provide icon or leading');

  final IconData? icon;

  /// Overrides [icon] for the one row ("History") whose best glyph isn't
  /// in Material Icons — a builder, not a prebuilt widget, so it still
  /// gets tinted with the same `onSurfaceMuted` [icon] rows use.
  final Widget Function(Color color)? leading;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            leading?.call(palette.onSurfaceMuted) ??
                Icon(icon, color: palette.onSurfaceMuted, size: 22),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.bodyMedium),
                  Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: palette.onSurfaceFaint),
          ],
        ),
      ),
    );
  }
}
