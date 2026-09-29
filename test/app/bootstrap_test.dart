import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:untitled5/app/bootstrap.dart';
import 'package:untitled5/app/config/environment.dart';
import 'package:untitled5/app/di/injector.dart';

/// Covers `bootstrap()`'s Phase 11 onboarding gate — the one piece of
/// bootstrap.dart with real conditional logic (everything else is
/// straight-line setup). It calls the real `runApp()` rather than
/// `tester.pumpWidget()` since that's the thing under test; a `pump()`
/// after it renders the first frame, same as `runApp` does outside tests.
void main() {
  tearDown(() async {
    await sl.reset();
  });

  testWidgets('a fresh install (no persisted flag) boots straight to Onboarding', (tester) async {
    SharedPreferences.setMockInitialValues({});

    await bootstrap(const Environment(flavor: BuildFlavor.dev));
    await tester.pump();

    expect(find.text('Place your phone face-down'), findsOneWidget);
  });

  testWidgets('a returning user (flag already set) boots straight to Home', (tester) async {
    SharedPreferences.setMockInitialValues({'settings.hasSeenOnboarding': true});

    await bootstrap(const Environment(flavor: BuildFlavor.dev));
    await tester.pump();

    expect(find.text('FocusGuard'), findsOneWidget);
    expect(find.text('Place your phone face-down'), findsNothing);
  });
}
