import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

import '../../domain/config/alarm_config.dart';
import '../../domain/repositories/alarm_player.dart';

const _alarmAssetPath = 'audio/alarm.mp3';

/// [AlarmPlayer] backed by a bundled audio asset (`assets/audio/alarm.mp3`),
/// looped via `audioplayers` for the duration of the alarm.
///
/// Vibration keeps pulsing alongside the looping audio, on
/// [AlarmConfig.pulseInterval] — sound alone is muted by silent/DND modes
/// (spec §14 requires "clearly audible", not just "plays a sound"), so
/// haptic feedback stays as a second, independent channel.
///
/// If the asset genuinely fails to play (corrupt asset, no codec support,
/// missing platform implementation), the playback error is caught rather
/// than left to fail the alarm silently (spec §31's "never silently claim
/// [something] is active when it isn't" applies here too): the vibration
/// pulse then also re-triggers [SystemSound.play], so the alarm degrades
/// to "still audible and tactile," never to nothing.
///
/// The real [AudioPlayer] is created lazily, on the first [start()], not in
/// this class's constructor. `AudioPlayer()` itself makes an async
/// platform-channel call ([GlobalAudioScope.ensureInitialized]) — and this
/// class is constructed eagerly at app startup (`AlarmCubit` is an eager DI
/// singleton, listening for violations before any session exists). Touching
/// that channel at construction time, before a violation has ever happened,
/// has no benefit and only adds a startup-time platform dependency —
/// including in tests that exercise the DI graph without a real audio
/// platform channel available.
class AssetAlarmPlayer implements AlarmPlayer {
  AssetAlarmPlayer({AudioPlayer? audioPlayer}) : _injectedPlayer = audioPlayer;

  final AudioPlayer? _injectedPlayer;
  AudioPlayer? _audioPlayer;
  Timer? _vibrationTicker;
  bool _playing = false;
  bool _assetPlaybackFailed = false;

  @override
  void start() {
    if (_playing) return;
    _playing = true;
    _assetPlaybackFailed = false;
    final player = _audioPlayer ??= _injectedPlayer ?? AudioPlayer();

    unawaited(_startAssetPlayback(player));
    _pulse();
    _vibrationTicker = Timer.periodic(
      AlarmConfig.pulseInterval,
      (_) => _pulse(),
    );
  }

  Future<void> _startAssetPlayback(AudioPlayer player) async {
    try {
      await player.setReleaseMode(ReleaseMode.loop);
      await player.play(AssetSource(_alarmAssetPath));
    } catch (_) {
      _assetPlaybackFailed = true;
    }
  }

  void _pulse() {
    HapticFeedback.vibrate();
    if (_assetPlaybackFailed) SystemSound.play(SystemSoundType.alert);
  }

  @override
  void stop() {
    if (!_playing) return;
    _playing = false;
    _vibrationTicker?.cancel();
    _vibrationTicker = null;
    unawaited(_audioPlayer?.stop());
  }
}
