import 'package:flutter/material.dart';

import '../../../../app/di/injector.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/error/user_facing_message.dart';
import '../../../../design/ambient_background.dart';
import '../../../../design/hairline.dart';
import '../../../session_history/presentation/format_session_record.dart';
import '../../domain/entities/community_history_entry.dart';
import '../../domain/repositories/community_session_repository.dart';
import '../participant_status_label.dart';

/// This device's own Community Mode history (spec Phase 11) — every room
/// session it's participated in, newest first. Unlike Personal Mode's
/// `SessionHistoryPage`, nothing is recorded locally: it's a one-time
/// fetch plus pull-to-refresh straight from Supabase (see
/// `CommunitySessionRepository.getMyHistory`'s doc comment for why that's
/// the right data source here), the same "one-time fetch, no live
/// updates" choice `WaitingRoomPage`'s roster already made for the same
/// reason — nothing here needs to update while the screen is open.
///
/// [formatMinutes]/[formatSessionDate] and [participantStatusLabel] are
/// reused from Personal Mode's history and the host dashboard
/// respectively, not reimplemented — same reasoning as
/// `CommunitySessionPage` reusing `formatDuration`/`phoneStateLabel`.
class CommunityHistoryPage extends StatefulWidget {
  CommunityHistoryPage({
    super.key,
    CommunitySessionRepository? communitySessionRepository,
  }) : communitySessionRepository =
           communitySessionRepository ?? sl<CommunitySessionRepository>();

  final CommunitySessionRepository communitySessionRepository;

  @override
  State<CommunityHistoryPage> createState() => _CommunityHistoryPageState();
}

class _CommunityHistoryPageState extends State<CommunityHistoryPage> {
  List<CommunityHistoryEntry>? _entries;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final result = await widget.communitySessionRepository.getMyHistory();
    if (!mounted) return;
    result.fold(
      (entries) => setState(() {
        _entries = entries;
        _errorMessage = null;
      }),
      (failure) => setState(() => _errorMessage = userFacingMessage(failure)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final entries = _entries;

    return AmbientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Community History')),
        body: SafeArea(
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              children: [
                if (_errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.md,
                    ),
                    child: Text(
                      _errorMessage!,
                      style: TextStyle(color: palette.violation),
                    ),
                  )
                else if (entries == null)
                  const SizedBox.shrink()
                else if (entries.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xxl,
                    ),
                    child: Column(
                      children: [
                        Text(
                          'No community sessions yet.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Your completed community sessions will appear here.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  )
                else
                  for (final entry in entries) ...[
                    _HistoryTile(entry: entry),
                    const Hairline(),
                  ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.entry});

  final CommunityHistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (label, color) = participantStatusLabel(entry.state, scheme);
    final statusText = entry.violationCount > 0
        ? '$label · ${entry.violationCount}'
        : label;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.roomName,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                Text(
                  '${formatSessionDate(entry.joinedAt)} · ${formatMinutes(Duration(seconds: entry.durationSeconds))}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Text(statusText, style: TextStyle(color: color)),
        ],
      ),
    );
  }
}
