import 'package:flutter_test/flutter_test.dart';

/// Stands in for `pumpAndSettle()` on screens that sit on
/// `AmbientBackground`, whose glow drifts continuously and so never lets
/// `pumpAndSettle` see an idle frame. Advances one second in 100 ms steps —
/// enough for route transitions, dialogs and the one-shot entrance
/// animations to finish.
Future<void> pumpSettled(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
