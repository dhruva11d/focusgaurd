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
/// reading a mutable global.
///
/// [supabaseUrl]/[supabaseKey] back Community Mode (spec: Supabase +
/// PostgreSQL + Realtime + Auth) — Personal Mode never reads these and
/// never touches the network, per the "Personal Mode stays completely
/// independent of the backend" rule. [supabaseKey] is the *publishable*
/// key, which is designed to be embedded in a client this way — Row Level
/// Security in Postgres (see `supabase/schema.sql`) is what actually
/// authorizes access, not keeping this key secret. The `service_role` key
/// must never appear here or anywhere in this app.
class Environment {
  const Environment({
    required this.flavor,
    required this.supabaseUrl,
    required this.supabaseKey,
  });

  final BuildFlavor flavor;
  final String supabaseUrl;
  final String supabaseKey;

  bool get isDev => flavor == BuildFlavor.dev;
  bool get isProd => flavor == BuildFlavor.prod;
}
