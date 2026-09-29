import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injector.dart';
import '../../../../app/router/app_routes.dart';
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
    context.goNamed(mode == FocusMode.personal ? AppRoutes.homeName : AppRoutes.communityName);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('FocusGuard')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Choose your focus mode', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 20),
              _ModeTile(
                icon: Icons.person_outline,
                title: 'Personal',
                subtitle: 'Focus privately on your own.',
                onTap: () => _choose(context, FocusMode.personal),
              ),
              const SizedBox(height: 12),
              _ModeTile(
                icon: Icons.groups_outlined,
                title: 'Community',
                subtitle: 'Focus together with a class, group, or team.',
                onTap: () => _choose(context, FocusMode.community),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({required this.icon, required this.title, required this.subtitle, required this.onTap});

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Icon(icon, size: 32, color: Theme.of(context).colorScheme.primary),
        title: Text(title, style: Theme.of(context).textTheme.titleMedium),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
