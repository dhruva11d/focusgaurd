import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injector.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/error/user_facing_message.dart';
import '../../../../design/ambient_background.dart';
import '../../../../design/duration_picker.dart';
import '../../../../design/glass_text_field.dart';
import '../../../../design/primary_action_button.dart';
import '../../../../design/section_label.dart';
import '../../../auth/domain/repositories/auth_repository.dart';
import '../../domain/community_limits.dart';
import '../../domain/repositories/room_repository.dart';
import '../waiting_room_args.dart';

const int _defaultDurationMinutes = 25;

/// Room Setup (spec Part 6): the host configures a room name and the
/// session's focus duration, then creates the room. No "your name" field —
/// that predates the account system; the display name now comes from the
/// signed-in account (spec Part 31's MVP identity rules are superseded by
/// the real account system every other Community screen already uses, see
/// [CommunityHomePage]).
///
/// The chosen duration is carried to the Waiting Room via
/// [WaitingRoomArgs.hostDurationSeconds] — creating the room itself still
/// doesn't create a `community_sessions` row (Phase 4/5's "room only, no
/// session yet" scope holds); "Start Session" on the Waiting Room is what
/// actually uses this value (Phase 6).
///
/// [authRepository]/[roomRepository] default to the DI-registered
/// singletons — same constructor-injection-with-`sl`-fallback pattern used
/// throughout this project.
class CreateRoomPage extends StatefulWidget {
  CreateRoomPage({
    super.key,
    AuthRepository? authRepository,
    RoomRepository? roomRepository,
  }) : authRepository = authRepository ?? sl<AuthRepository>(),
       roomRepository = roomRepository ?? sl<RoomRepository>();

  final AuthRepository authRepository;
  final RoomRepository roomRepository;

  @override
  State<CreateRoomPage> createState() => _CreateRoomPageState();
}

class _CreateRoomPageState extends State<CreateRoomPage> {
  final _nameController = TextEditingController();
  int _selectedMinutes = _defaultDurationMinutes;
  bool _submitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  bool get _canSubmit => !_submitting && _nameController.text.trim().isNotEmpty;

  int get _durationMinutes => _selectedMinutes <= 0 ? 30 : _selectedMinutes;

  Future<void> _createRoom() async {
    final roomName = _nameController.text.trim();

    setState(() => _submitting = true);

    final accountResult = await widget.authRepository.currentAccount();
    final hostUserId = accountResult.fold((account) => account?.id, (failure) {
      _showError(userFacingMessage(failure));
      return null;
    });
    if (hostUserId == null) {
      if (mounted) setState(() => _submitting = false);
      return;
    }

    final roomResult = await widget.roomRepository.createRoom(
      name: roomName,
      hostUserId: hostUserId,
    );
    if (!mounted) return;
    setState(() => _submitting = false);

    roomResult.fold(
      (room) => context.goNamed(
        AppRoutes.waitingRoomName,
        extra: WaitingRoomArgs(
          room: room,
          currentUserId: hostUserId,
          hostDurationSeconds: _durationMinutes * 60,
        ),
      ),
      (failure) => _showError(userFacingMessage(failure)),
    );
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return AmbientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('New Room')),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionLabel('Room name'),
                const SizedBox(height: AppSpacing.sm),
                GlassTextField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  maxLength: CommunityLimits.maxRoomNameLength,
                  hintText: 'e.g. MCA Focus',
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: AppSpacing.lg),
                const SectionLabel('Focus duration'),
                const SizedBox(height: AppSpacing.sm),
                DurationPicker(
                  initialMinutes: _selectedMinutes,
                  onChanged: (minutes) =>
                      setState(() => _selectedMinutes = minutes),
                ),
                const SizedBox(height: AppSpacing.xl),
                PrimaryActionButton(
                  label: _submitting ? 'Creating…' : 'Create Room',
                  onPressed: _canSubmit ? _createRoom : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
