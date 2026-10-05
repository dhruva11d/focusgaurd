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
import '../../../../design/section_label.dart';
import '../../../../design/vuesax_icons.dart';
import '../../../auth/domain/entities/account.dart';
import '../../../auth/domain/repositories/auth_repository.dart';
import '../../../mode_selection/domain/entities/focus_mode.dart';
import '../../../settings/domain/repositories/settings_repository.dart';
import '../../domain/entities/room.dart';
import '../../domain/repositories/room_repository.dart';
import '../waiting_room_args.dart';

const _fallbackDurationSeconds = 25 * 60;

/// Community Mode's home. Only a Host sees "Create a room"; everyone sees
/// the rooms they belong to. Opening one of those rooms needs no code —
/// membership was granted once, at the first join.
class CommunityHomePage extends StatefulWidget {
  CommunityHomePage({
    super.key,
    AuthRepository? authRepository,
    RoomRepository? roomRepository,
    SettingsRepository? settingsRepository,
  }) : authRepository = authRepository ?? sl<AuthRepository>(),
       roomRepository = roomRepository ?? sl<RoomRepository>(),
       settingsRepository = settingsRepository ?? sl<SettingsRepository>();

  final AuthRepository authRepository;
  final RoomRepository roomRepository;
  final SettingsRepository settingsRepository;

  @override
  State<CommunityHomePage> createState() => _CommunityHomePageState();
}

class _CommunityHomePageState extends State<CommunityHomePage> {
  Account? _account;
  List<Room>? _rooms;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final accountResult = await widget.authRepository.currentAccount();
    final account = accountResult.fold((account) => account, (_) => null);
    final roomsResult = await widget.roomRepository.listMyRooms();
    if (!mounted) return;
    setState(() {
      _account = account;
      roomsResult.fold(
        (rooms) => _rooms = rooms,
        (failure) => _error = failure.message,
      );
    });
  }

  Future<void> _openRoom(Room room) async {
    final account = _account;
    if (account == null) return;
    final isHost = room.hostId == account.id;
    final defaultDuration = await widget.settingsRepository
        .getDefaultFocusDuration();
    if (!mounted) return;
    context.pushNamed(
      AppRoutes.waitingRoomName,
      extra: WaitingRoomArgs(
        room: room,
        currentUserId: account.id,
        hostDurationSeconds: isHost
            ? (defaultDuration?.inSeconds ?? _fallbackDurationSeconds)
            : null,
      ),
    );
  }

  Future<void> _switchToPersonal() async {
    await widget.settingsRepository.setLastFocusMode(FocusMode.personal);
    if (!mounted) return;
    context.goNamed(AppRoutes.homeName);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isHost = _account?.role == AccountRole.host;

    return AmbientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Community'),
          actions: [
            IconButton(
              icon: const Icon(Icons.person_outline),
              tooltip: 'Switch to Personal',
              onPressed: _switchToPersonal,
            ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.xl),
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
                    if (isHost)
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
              if (isHost) const SizedBox(height: AppSpacing.xl),
              _QuietActionRow(
                icon: Icons.qr_code_2_outlined,
                title: 'Join a room',
                subtitle: 'Enter a room code once to become a member.',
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
                onTap: () => context.pushNamed(AppRoutes.communityHistoryName),
              ),
              const Hairline(),
              const SizedBox(height: AppSpacing.xl),
              const SectionLabel('Your rooms'),
              const SizedBox(height: AppSpacing.sm),
              _buildRooms(palette),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRooms(AppPalette palette) {
    final error = _error;
    if (error != null) {
      return Text(error, style: TextStyle(color: palette.violation));
    }
    final rooms = _rooms;
    if (rooms == null) {
      return const SizedBox.shrink();
    }
    if (rooms.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Text(
          'No rooms yet. Join one with a code, or host your own.',
          style: TextStyle(color: palette.onSurfaceMuted),
        ),
      );
    }
    final myId = _account?.id;
    return Column(
      children: [
        for (final room in rooms) ...[
          _QuietActionRow(
            icon: Icons.groups_2_outlined,
            title: room.name,
            subtitle: room.hostId == myId ? 'You host this room' : 'Member',
            onTap: () => _openRoom(room),
          ),
          const Hairline(),
        ],
      ],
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
