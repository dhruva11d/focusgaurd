import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/config/environment.dart';

/// The one place `Supabase.initialize()` is ever called — lazily, the
/// first time a Community Mode repository actually needs the client, not
/// at app startup. `Supabase.initialize()` is itself idempotent (a second
/// call is a no-op), so this needs no extra guard of its own.
///
/// Personal Mode, Mode Selection, and Community Home never construct or
/// call this — only `IdentityRepository`/`RoomRepository` implementations
/// do, which is what keeps "Personal Mode never touches the network" true
/// in practice, not just in intent.
class SupabaseClientProvider {
  SupabaseClientProvider(this._environment);

  final Environment _environment;

  Future<SupabaseClient> client() async {
    await Supabase.initialize(
      url: _environment.supabaseUrl,
      publishableKey: _environment.supabaseKey,
    );
    return Supabase.instance.client;
  }
}
