import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injector.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/error/user_facing_message.dart';
import '../../../../design/ambient_background.dart';
import '../../../../design/glass_text_field.dart';
import '../../../../design/primary_action_button.dart';
import '../../../../design/section_label.dart';
import '../../../auth/domain/repositories/auth_repository.dart';
import '../../domain/repositories/room_repository.dart';
import '../waiting_room_args.dart';

const int _roomCodeLength = 6;

/// Join Room (spec Part 9): enter the 6-digit numeric room code — the
/// format the schema itself enforces (`rooms.code` `check (code ~
/// '^[0-9]{6}$')`), so this screen only ever lets a well-formed code be
/// submitted. No "your name" field — that predates the account system; the
/// display name now comes from the signed-in account, same as every other
/// Community screen (see [CommunityHomePage]).
///
/// QR scanning (spec Part 8's "primary" join method) is still not built —
/// see this project's Phase 3 notes for why; the manual code remains the
/// plan's own documented fallback and, for now, the only path.
///
/// [authRepository]/[roomRepository] default to the DI-registered
/// singletons — same constructor-injection-with-`sl`-fallback pattern used
/// throughout this project.
class JoinRoomPage extends StatefulWidget {
  JoinRoomPage({
    super.key,
    AuthRepository? authRepository,
    RoomRepository? roomRepository,
  }) : authRepository = authRepository ?? sl<AuthRepository>(),
       roomRepository = roomRepository ?? sl<RoomRepository>();

  final AuthRepository authRepository;
  final RoomRepository roomRepository;

  @override
  State<JoinRoomPage> createState() => _JoinRoomPageState();
}

class _JoinRoomPageState extends State<JoinRoomPage> {
  final _codeController = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  bool get _canSubmit => !_submitting && _codeController.text.length == _roomCodeLength;

  Future<void> _joinRoom() async {
    final code = _codeController.text;

    setState(() => _submitting = true);

    final accountResult = await widget.authRepository.currentAccount();
    final userId = accountResult.fold((account) => account?.id, (failure) {
      _showError(userFacingMessage(failure));
      return null;
    });
    if (userId == null) {
      if (mounted) setState(() => _submitting = false);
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

    final joinResult = await widget.roomRepository.joinRoom(
      roomId: room.id,
      userId: userId,
    );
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
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return AmbientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Join Room')),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionLabel('Room code'),
                const SizedBox(height: AppSpacing.sm),
                GlassTextField(
                  controller: _codeController,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.headlineSmall?.copyWith(letterSpacing: 8),
                  maxLength: _roomCodeLength,
                  showCounter: false,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  hintText: '482913',
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: AppSpacing.xl),
                PrimaryActionButton(
                  label: _submitting ? 'Joining…' : 'Join Room',
                  onPressed: _canSubmit ? _joinRoom : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
