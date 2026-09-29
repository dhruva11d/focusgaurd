import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injector.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../core/error/user_facing_message.dart';
import '../../../settings/domain/repositories/settings_repository.dart';
import '../../domain/community_limits.dart';
import '../../domain/repositories/identity_repository.dart';
import '../../domain/repositories/room_repository.dart';
import '../waiting_room_args.dart';

const List<int> _presetMinutes = [15, 25, 45, 60];
const int _customSentinelMinutes = -1;

/// Room Setup (spec Part 6): the host configures a room name and the
/// session's focus duration, plus their display name (spec Part 31: MVP
/// identity is just a name), then creates the room.
///
/// The chosen duration is carried to the Waiting Room via
/// [WaitingRoomArgs.hostDurationSeconds] — creating the room itself still
/// doesn't create a `community_sessions` row (Phase 4/5's "room only, no
/// session yet" scope holds); "Start Session" on the Waiting Room is what
/// actually uses this value (Phase 6).
///
/// [identityRepository]/[roomRepository]/[settingsRepository] default to
/// the DI-registered singletons — same constructor-injection-with-`sl`-
/// fallback pattern used throughout this project.
class CreateRoomPage extends StatefulWidget {
  CreateRoomPage({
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
  State<CreateRoomPage> createState() => _CreateRoomPageState();
}

class _CreateRoomPageState extends State<CreateRoomPage> {
  final _nameController = TextEditingController();
  final _displayNameController = TextEditingController();
  int _selectedMinutes = _presetMinutes[1];
  bool _customSelected = false;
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
    _nameController.dispose();
    _displayNameController.dispose();
    super.dispose();
  }

  bool get _canSubmit =>
      !_submitting && _nameController.text.trim().isNotEmpty && _displayNameController.text.trim().isNotEmpty;

  int get _durationMinutes => _selectedMinutes <= 0 ? 30 : _selectedMinutes;

  Future<void> _createRoom() async {
    final roomName = _nameController.text.trim();
    final displayName = _displayNameController.text.trim();

    setState(() => _submitting = true);
    await widget.settingsRepository.setCommunityDisplayName(displayName);

    final identityResult = await widget.identityRepository.ensureIdentity(displayName);
    final hostUserId = identityResult.fold((userId) => userId, (failure) {
      _showError(userFacingMessage(failure));
      return null;
    });
    if (hostUserId == null) {
      setState(() => _submitting = false);
      return;
    }

    final roomResult = await widget.roomRepository.createRoom(name: roomName, hostUserId: hostUserId);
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
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New Room')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Room name', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              TextField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                maxLength: CommunityLimits.maxRoomNameLength,
                decoration: const InputDecoration(hintText: 'e.g. MCA Focus', border: OutlineInputBorder()),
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
              Text('Focus duration', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  for (final minutes in _presetMinutes)
                    ChoiceChip(
                      label: Text('$minutes min'),
                      selected: !_customSelected && _selectedMinutes == minutes,
                      onSelected: (_) => setState(() {
                        _customSelected = false;
                        _selectedMinutes = minutes;
                      }),
                    ),
                  ChoiceChip(
                    label: const Text('Custom'),
                    selected: _customSelected,
                    onSelected: (_) => setState(() {
                      _customSelected = true;
                      if (_presetMinutes.contains(_selectedMinutes)) {
                        _selectedMinutes = _customSentinelMinutes;
                      }
                    }),
                  ),
                ],
              ),
              if (_customSelected) ...[
                const SizedBox(height: 20),
                Text(
                  '${_selectedMinutes <= 0 ? 30 : _selectedMinutes} min',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                Slider(
                  min: 1,
                  max: 180,
                  divisions: 179,
                  value: (_selectedMinutes <= 0 ? 30 : _selectedMinutes).toDouble(),
                  onChanged: (value) => setState(() => _selectedMinutes = value.round()),
                ),
              ],
              const SizedBox(height: 28),
              FilledButton(
                onPressed: _canSubmit ? _createRoom : null,
                child: _submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Create Room'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
