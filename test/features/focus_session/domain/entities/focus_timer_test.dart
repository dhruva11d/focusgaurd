import 'package:flutter_test/flutter_test.dart';
import 'package:untitled5/features/focus_session/domain/entities/focus_timer.dart';

void main() {
  group('FocusTimer', () {
    test('initial() starts idle with the full duration remaining', () {
      final timer = FocusTimer.initial(const Duration(minutes: 25));

      expect(timer.status, FocusTimerStatus.idle);
      expect(timer.remaining, const Duration(minutes: 25));
      expect(timer.totalDuration, const Duration(minutes: 25));
      expect(timer.elapsed, Duration.zero);
    });

    test('start() transitions idle to running', () {
      final timer = FocusTimer.initial(const Duration(minutes: 25)).start();

      expect(timer.status, FocusTimerStatus.running);
    });

    test('start() is a no-op once already running', () {
      final running = FocusTimer.initial(const Duration(minutes: 25)).start();
      final startedAgain = running.start();

      expect(startedAgain, running);
    });

    test('tick() while idle does not advance the countdown', () {
      final timer = FocusTimer.initial(const Duration(minutes: 25));

      final ticked = timer.tick(const Duration(seconds: 1));

      expect(ticked, timer);
      expect(ticked.remaining, const Duration(minutes: 25));
    });

    test('tick() while running advances remaining by the elapsed amount', () {
      final timer = FocusTimer.initial(const Duration(minutes: 25)).start();

      final ticked = timer.tick(const Duration(seconds: 1));

      expect(ticked.remaining, const Duration(minutes: 25) - const Duration(seconds: 1));
      expect(ticked.status, FocusTimerStatus.running);
    });

    test('pause() stops the countdown from advancing on further ticks', () {
      var timer = FocusTimer.initial(const Duration(minutes: 1)).start();
      timer = timer.tick(const Duration(seconds: 10));
      timer = timer.pause();

      final afterPausedTick = timer.tick(const Duration(seconds: 10));

      expect(afterPausedTick.status, FocusTimerStatus.paused);
      expect(afterPausedTick.remaining, timer.remaining);
    });

    test('resume() lets the countdown advance again after a pause', () {
      var timer = FocusTimer.initial(const Duration(minutes: 1)).start();
      timer = timer.tick(const Duration(seconds: 10)).pause();
      timer = timer.resume();

      final ticked = timer.tick(const Duration(seconds: 10));

      expect(ticked.status, FocusTimerStatus.running);
      expect(ticked.remaining, const Duration(seconds: 40));
    });

    test('pause() is a no-op unless currently running', () {
      final idle = FocusTimer.initial(const Duration(minutes: 1));

      expect(idle.pause(), idle);
    });

    test('resume() is a no-op unless currently paused', () {
      final running = FocusTimer.initial(const Duration(minutes: 1)).start();

      expect(running.resume(), running);
    });

    test('ticking exactly to zero reports completed with zero remaining', () {
      var timer = FocusTimer.initial(const Duration(seconds: 30)).start();

      timer = timer.tick(const Duration(seconds: 30));

      expect(timer.status, FocusTimerStatus.completed);
      expect(timer.remaining, Duration.zero);
    });

    test('a tick larger than the remaining time clamps to zero, not negative', () {
      var timer = FocusTimer.initial(const Duration(seconds: 30)).start();

      timer = timer.tick(const Duration(seconds: 45));

      expect(timer.status, FocusTimerStatus.completed);
      expect(timer.remaining, Duration.zero);
    });

    test('ticking after completion is a no-op', () {
      var timer = FocusTimer.initial(const Duration(seconds: 30)).start();
      timer = timer.tick(const Duration(seconds: 30));
      final completed = timer;

      final tickedAgain = timer.tick(const Duration(seconds: 5));

      expect(tickedAgain, completed);
    });

    test('stop() ends the countdown early as stopped, distinct from completed', () {
      var timer = FocusTimer.initial(const Duration(minutes: 25)).start();
      timer = timer.tick(const Duration(minutes: 1));

      final stopped = timer.stop();

      expect(stopped.status, FocusTimerStatus.stopped);
      expect(stopped.remaining, const Duration(minutes: 24));
    });

    test('stop() does not overwrite an already-completed timer', () {
      var timer = FocusTimer.initial(const Duration(seconds: 10)).start();
      timer = timer.tick(const Duration(seconds: 10));

      final stopped = timer.stop();

      expect(stopped.status, FocusTimerStatus.completed);
    });

    test('every method returns a new instance, leaving the original untouched', () {
      final original = FocusTimer.initial(const Duration(minutes: 1));

      final started = original.start();

      expect(original.status, FocusTimerStatus.idle);
      expect(started.status, FocusTimerStatus.running);
      expect(identical(original, started), isFalse);
    });
  });
}
