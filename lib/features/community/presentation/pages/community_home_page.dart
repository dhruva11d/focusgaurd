import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injector.dart';
import '../../../../app/router/app_routes.dart';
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
    return Scaffold(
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
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Focus together.', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 20),
              _CommunityActionTile(
                icon: Icons.add_circle_outline,
                title: 'Create a room',
                subtitle: 'Start a shared focus session.',
                onTap: () => context.goNamed(AppRoutes.createRoomName),
              ),
              const SizedBox(height: 12),
              _CommunityActionTile(
                icon: Icons.qr_code_2_outlined,
                title: 'Join a room',
                subtitle: 'Enter a room with a 6-digit code.',
                onTap: () => context.goNamed(AppRoutes.joinRoomName),
              ),
              const SizedBox(height: 12),
              _CommunityActionTile(
                icon: Icons.history,
                title: 'History',
                subtitle: 'Your past community sessions.',
                onTap: () => context.goNamed(AppRoutes.communityHistoryName),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CommunityActionTile extends StatelessWidget {
  const _CommunityActionTile({required this.icon, required this.title, required this.subtitle, required this.onTap});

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
