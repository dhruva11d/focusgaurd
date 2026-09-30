/// The Supabase project backing Community Mode.
///
/// Both flavors point at the same project for now (a single dev/prototype
/// project) — kept as one named constant, not duplicated across
/// `main_dev.dart`/`main_prod.dart`/`main.dart`, so the day a separate
/// prod project exists, only this file (or per-flavor values passed from
/// each entry point) needs to change.
///
/// [supabaseKey] is the *publishable* key — safe to ship in a client app.
/// Row Level Security in Postgres (`supabase/schema.sql`) is what actually
/// authorizes access. The `service_role` key must never be added here.
abstract final class SupabaseConfig {
  static const String supabaseUrl = 'https://ohgumujmqanbpgbhisxu.supabase.co';
  static const String supabaseKey =
      'sb_publishable_9oJQk0diZXkotH79w025Ag_l-c5v6xK';
}
