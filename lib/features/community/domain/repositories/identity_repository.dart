import '../../../../core/error/result.dart';

/// Community Mode's identity — Supabase Anonymous Auth plus a `profiles`
/// row, with zero login UI (see `Environment`'s doc comment on why the
/// publishable key is safe to embed, and `supabase/schema.sql` for why
/// this exists: RLS needs a real `auth.uid()` to authorize against).
///
/// Deliberately never called by Personal Mode or Mode Selection — only
/// actually creating/joining a room touches this, which is the first
/// point anywhere in the app that talks to the network.
abstract class IdentityRepository {
  /// Ensures an anonymous auth session exists (signing in if this is the
  /// first time), then ensures a `profiles` row exists for it with
  /// [displayName]. Returns the user's id (`auth.uid()`) on success.
  Future<Result<String>> ensureIdentity(String displayName);
}
