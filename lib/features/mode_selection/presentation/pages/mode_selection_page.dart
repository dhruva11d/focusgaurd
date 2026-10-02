import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injector.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_gradients.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../design/ambient_background.dart';
import '../../../../design/fade_slide_in.dart';
import '../../../../design/glow_action_tile.dart';
import '../../../../design/section_label.dart';
import '../../../../design/vuesax_icons.dart';
import '../../../settings/domain/repositories/settings_repository.dart';
import '../../domain/entities/focus_mode.dart';

/// The app-level fork between Personal and Community Mode.
///
/// Shown once, right after onboarding, and never again automatically once
/// a mode has been chosen (`bootstrap.dart` boots straight into the last
/// mode) — the user can always come back here via Settings' "Switch mode."
/// Choosing Personal never touches the network; choosing Community is the
/// first point anywhere in the app that will (once Community Mode is
/// actually built — for now it's a placeholder, spec Part 44).
///
/// [settingsRepository] defaults to the DI-registered singleton — same
/// constructor-injection-with-`sl`-fallback pattern as `SessionSetupPage`.
class ModeSelectionPage extends StatelessWidget {
  ModeSelectionPage({super.key, SettingsRepository? settingsRepository})
    : settingsRepository = settingsRepository ?? sl<SettingsRepository>();

  final SettingsRepository settingsRepository;

  Future<void> _choose(BuildContext context, FocusMode mode) async {
    await settingsRepository.setLastFocusMode(mode);
    if (!context.mounted) return;
    context.goNamed(
      mode == FocusMode.personal ? AppRoutes.homeName : AppRoutes.communityName,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AmbientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(
            'FocusGuard',
            style: AppTypography.appName(context.palette.onSurface),
          ),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionLabel('Choose your focus mode'),
                const SizedBox(height: AppSpacing.lg),
                FadeSlideIn(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      GlowActionTile(
                        icon: Icons.person_outline,
                        title: 'Personal',
                        subtitle: 'Focus privately on your own.',
                        gradientColors: AppGradients.accent,
                        onTap: () => _choose(context, FocusMode.personal),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      GlowActionTile(
                        leading: (color) => ImageIcon(
                          const AssetImage(VuesaxIcons.people),
                          size: 28,
                          color: color,
                        ),
                        title: 'Community',
                        subtitle:
                            'Focus together with a class, group, or team.',
                        gradientColors: AppGradients.accent,
                        onTap: () => _choose(context, FocusMode.community),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
