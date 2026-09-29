import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injector.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../core/error/user_facing_message.dart';
import '../../../settings/domain/repositories/settings_repository.dart';
import '../../domain/community_limits.dart';
import '../../domain/repositories/identity_repository.dart';
import '../../domain/repositories/room_repository.dart';
import '../waiting_room_args.dart';

const int _roomCodeLength = 6;

/// Join Room (spec Part 9): enter the 6-digit numeric room code — the
/// format the schema itself enforces (`rooms.code` `check (code ~
/// '^[0-9]{6}$')`), so this screen only ever lets a well-formed code be
/// submitted — plus a display name (spec Part 10's MVP identity: a name,
/// nothing more).
///
/// QR scanning (spec Part 8's "primary" join method) is still not built —
/// see this project's Phase 3 notes for why; the manual code remains the
/// plan's own documented fallback and, for now, the only path.
///
/// [identityRepository]/[roomRepository]/[settingsRepository] default to
/// the DI-registered singletons — same constructor-injection-with-`sl`-
/// fallback pattern used throughout this project.
class JoinRoomPage extends StatefulWidget {
  JoinRoomPage({
    super.key,
    IdentityRepository? identityRepository,
    RoomRepository? roomRepository,
    SettingsRepository? settingsRepository,
  }) : identityRepository = identityRepository ?? sl<IdentityRepository>(),
       roomRepository = roomRepository ?? sl<RoomRepository>(),
       settingsRepository = settingsRepository ?? sl<SettingsRepository>();

  final IdentityRepository identityRepository;
  final RoomRepository roomRepository;
  final SettingsRepository settingsRepository;

  @override
  State<JoinRoomPage> createState() => _JoinRoomPageState();
}

class _JoinRoomPageState extends State<JoinRoomPage> {
  final _codeController = TextEditingController();
  final _displayNameController = TextEditingController();
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _loadDisplayName();
  }

  Future<void> _loadDisplayName() async {
    final persisted = await widget.settingsRepository.getCommunityDisplayName();
    if (persisted == null || !mounted) return;
    setState(() => _displayNameController.text = persisted);
  }

  @override
  void dispose() {
    _codeController.dispose();
    _displayNameController.dispose();
    super.dispose();
  }

  bool get _canSubmit =>
      !_submitting &&
      _codeController.text.length == _roomCodeLength &&
      _displayNameController.text.trim().isNotEmpty;

  Future<void> _joinRoom() async {
    final code = _codeController.text;
    final displayName = _displayNameController.text.trim();

    setState(() => _submitting = true);
    await widget.settingsRepository.setCommunityDisplayName(displayName);

    final identityResult = await widget.identityRepository.ensureIdentity(displayName);
    final userId = identityResult.fold((userId) => userId, (failure) {
      _showError(userFacingMessage(failure));
      return null;
    });
    if (userId == null) {
      setState(() => _submitting = false);
      return;
    }

    final roomResult = await widget.roomRepository.findOpenRoomByCode(code);
    final room = roomResult.fold((room) => room, (failure) {
      _showError(userFacingMessage(failure));
      return null;
    });
    if (room == null) {
      setState(() => _submitting = false);
      return;
    }

    final joinResult = await widget.roomRepository.joinRoom(roomId: room.id, userId: userId);
    if (!mounted) return;
    setState(() => _submitting = false);

    joinResult.fold(
      (_) => context.goNamed(
        AppRoutes.waitingRoomName,
        extra: WaitingRoomArgs(room: room, currentUserId: userId),
      ),
      (failure) => _showError(userFacingMessage(failure)),
    );
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Join Room')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Room code', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              TextField(
                controller: _codeController,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(letterSpacing: 8),
                maxLength: _roomCodeLength,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(hintText: '482913', counterText: '', border: OutlineInputBorder()),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 24),
              Text('Your name', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              TextField(
                controller: _displayNameController,
                textCapitalization: TextCapitalization.words,
                maxLength: CommunityLimits.maxDisplayNameLength,
                decoration: const InputDecoration(hintText: 'e.g. Dhruva', border: OutlineInputBorder()),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 28),
              FilledButton(
                onPressed: _canSubmit ? _joinRoom : null,
                child: _submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Join Room'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
