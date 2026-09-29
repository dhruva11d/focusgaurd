import 'package:untitled5/features/alarm/domain/repositories/alarm_player.dart';

/// Test double for [AlarmPlayer] that records calls instead of touching
/// any real platform channel.
class FakeAlarmPlayer implements AlarmPlayer {
  int startCount = 0;
  int stopCount = 0;
  bool get isPlaying => startCount > stopCount;

  @override
  void start() => startCount++;

  @override
  void stop() => stopCount++;
}
