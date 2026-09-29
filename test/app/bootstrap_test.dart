import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:untitled5/app/bootstrap.dart';
import 'package:untitled5/app/config/environment.dart';
import 'package:untitled5/app/di/injector.dart';

/// Covers `bootstrap()`'s onboarding and Personal/Community mode gates —
/// the only real conditional logic in bootstrap.dart (everything else is
/// straight-line setup). It calls the real `runApp()` rather than
/// `tester.pumpWidget()` since that's the thing under test; a `pump()`
/// after it renders the first frame, same as `runApp` does outside tests.
void main() {
  tearDown(() async {
    await sl.reset();
  });

  testWidgets('a fresh install (no persisted flag) boots straight to Onboarding', (tester) async {
    SharedPreferences.setMockInitialValues({});

    await bootstrap(const Environment(flavor: BuildFlavor.dev, supabaseUrl: '', supabaseKey: ''));
    await tester.pump();

    expect(find.text('Place your phone face-down'), findsOneWidget);
  });

  testWidgets('onboarding seen but no mode chosen yet boots straight to Mode Selection', (tester) async {
    SharedPreferences.setMockInitialValues({'settings.hasSeenOnboarding': true});

    await bootstrap(const Environment(flavor: BuildFlavor.dev, supabaseUrl: '', supabaseKey: ''));
    await tester.pump();

    expect(find.text('Choose your focus mode'), findsOneWidget);
  });

  testWidgets('a returning Personal Mode user boots straight to Home', (tester) async {
    SharedPreferences.setMockInitialValues({
      'settings.hasSeenOnboarding': true,
      'settings.lastFocusMode': 'personal',
    });

    await bootstrap(const Environment(flavor: BuildFlavor.dev, supabaseUrl: '', supabaseKey: ''));
    await tester.pump();

    expect(find.text('FocusGuard'), findsOneWidget);
    expect(find.text('Choose your focus mode'), findsNothing);
    expect(find.text('Place your phone face-down'), findsNothing);
  });

  testWidgets('a returning Community Mode user boots straight to Community home', (tester) async {
    SharedPreferences.setMockInitialValues({
      'settings.hasSeenOnboarding': true,
      'settings.lastFocusMode': 'community',
    });

    await bootstrap(const Environment(flavor: BuildFlavor.dev, supabaseUrl: '', supabaseKey: ''));
    await tester.pump();

    expect(find.text('Focus together.'), findsOneWidget);
    expect(find.text('Create a room'), findsOneWidget);
  });
}
