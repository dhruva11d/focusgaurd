/// Which build flavor the app is running as.
///
/// Independent of debug vs. release mode (`kDebugMode`/`kReleaseMode`) —
/// those distinguish whether the Dart VM/dev tooling is attached; this
/// distinguishes which *variant* was built (see the matching Android
/// Gradle product flavors in `android/app/build.gradle.kts`, and
/// `lib/main_dev.dart` / `lib/main_prod.dart`). A QA build can be `prod`
/// flavor built in debug mode, or `dev` flavor built in release mode —
/// the two axes are deliberately orthogonal.
enum BuildFlavor { dev, prod }

/// Compile-time-known environment configuration.
///
/// Registered once in the DI container at startup (see `bootstrap.dart`)
/// so any layer that needs it can ask for `sl<Environment>()` rather than
/// reading a mutable global — there is currently nothing environment-
/// specific to configure beyond the flavor itself (no backend, no API
/// keys), but this is the seam future phases hang environment-specific
/// behavior on without re-plumbing.
class Environment {
  const Environment({required this.flavor});

  final BuildFlavor flavor;

  bool get isDev => flavor == BuildFlavor.dev;
  bool get isProd => flavor == BuildFlavor.prod;
}
