import 'package:audioplayers/audioplayers.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:untitled5/features/alarm/data/repositories/asset_alarm_player.dart';
import 'package:untitled5/features/alarm/domain/config/alarm_config.dart';

class MockAudioPlayer extends Mock implements AudioPlayer {}

class FakeSource extends Fake implements Source {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    registerFallbackValue(FakeSource());
    registerFallbackValue(ReleaseMode.release);
  });

  group('AssetAlarmPlayer', () {
    late MockAudioPlayer audioPlayer;
    late List<MethodCall> platformSoundCalls;
    late List<MethodCall> hapticCalls;

    setUp(() {
      audioPlayer = MockAudioPlayer();
      when(() => audioPlayer.setReleaseMode(any())).thenAnswer((_) async {});
      when(() => audioPlayer.play(any())).thenAnswer((_) async {});
      when(() => audioPlayer.stop()).thenAnswer((_) async {});

      platformSoundCalls = [];
      hapticCalls = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'SystemSound.play') platformSoundCalls.add(call);
          if (call.method == 'HapticFeedback.vibrate') hapticCalls.add(call);
          return null;
        },
      );
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      );
    });

    test('start() loops the bundled asset and pulses vibration on the configured interval', () {
      fakeAsync((async) {
        final player = AssetAlarmPlayer(audioPlayer: audioPlayer);

        player.start();
        async.flushMicrotasks();

        verify(() => audioPlayer.setReleaseMode(ReleaseMode.loop)).called(1);
        verify(() => audioPlayer.play(any(that: isA<AssetSource>()))).called(1);
        expect(hapticCalls, hasLength(1));
        expect(platformSoundCalls, isEmpty); // asset succeeded — no system-sound fallback needed

        async.elapse(AlarmConfig.pulseInterval * 3);
        expect(hapticCalls, hasLength(4));
        expect(platformSoundCalls, isEmpty);

        player.stop();
      });
    });

    test('start() is idempotent — calling it again while already playing does not restart playback', () {
      fakeAsync((async) {
        final player = AssetAlarmPlayer(audioPlayer: audioPlayer);

        player.start();
        async.flushMicrotasks();
        player.start();
        async.flushMicrotasks();

        verify(() => audioPlayer.play(any())).called(1);
        expect(hapticCalls, hasLength(1));

        player.stop();
      });
    });

    test('stop() stops the audio player and halts further vibration pulses', () {
      fakeAsync((async) {
        final player = AssetAlarmPlayer(audioPlayer: audioPlayer);

        player.start();
        async.flushMicrotasks();
        player.stop();

        verify(() => audioPlayer.stop()).called(1);

        async.elapse(AlarmConfig.pulseInterval * 5);
        expect(hapticCalls, hasLength(1)); // no pulses landed after stop()
      });
    });

    test('stop() without a prior start() is a harmless no-op', () {
      final player = AssetAlarmPlayer(audioPlayer: audioPlayer);

      expect(player.stop, returnsNormally);
      verifyNever(() => audioPlayer.stop());
    });

    test('falls back to the system alert sound alongside vibration if asset playback fails', () {
      fakeAsync((async) {
        when(() => audioPlayer.play(any())).thenThrow(Exception('no codec on this device'));
        final player = AssetAlarmPlayer(audioPlayer: audioPlayer);

        player.start();
        async.flushMicrotasks();
        // The first pulse can race the failed play() future resolving —
        // advance to the next one so the fallback flag has settled.
        async.elapse(AlarmConfig.pulseInterval);

        expect(platformSoundCalls, isNotEmpty);
        expect(hapticCalls, isNotEmpty);

        player.stop();
      });
    });
  });
}
