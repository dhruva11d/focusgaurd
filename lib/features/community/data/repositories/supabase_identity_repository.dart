import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/error/result.dart';
import '../../domain/repositories/identity_repository.dart';
import '../supabase_client_provider.dart';

class SupabaseIdentityRepository implements IdentityRepository {
  SupabaseIdentityRepository(this._clientProvider);

  final SupabaseClientProvider _clientProvider;

  @override
  Future<Result<String>> ensureIdentity(String displayName) async {
    try {
      final client = await _clientProvider.client();

      var user = client.auth.currentUser;
      if (user == null) {
        final response = await client.auth.signInAnonymously();
        user = response.user;
      }
      if (user == null) {
        return _fail(
          const UnexpectedFailure('Anonymous sign-in returned no user'),
        );
      }

      // Only `id`/`display_name` are in the payload, so `created_at` (which
      // has a default and isn't included here) is left untouched by the
      // ON CONFLICT update on repeat calls.
      await client.from('profiles').upsert({
        'id': user.id,
        'display_name': displayName,
      });

      return Result.success(user.id);
    } on AuthException catch (e) {
      return _fail(UnexpectedFailure('Anonymous sign-in failed: ${e.message}'));
    } on PostgrestException catch (e) {
      return _fail(
        UnexpectedFailure(
          'Could not save your profile: ${e.message} (code: ${e.code})',
        ),
      );
    } catch (e) {
      return _fail(NetworkFailure('Could not reach the server: $e'));
    }
  }

  /// [AppFailure.message] is written for developers/logs (see
  /// `userFacingMessage`'s doc comment) — this is the "logs" half of that,
  /// so the real cause is visible in `flutter logs`/logcat instead of only
  /// ever surfacing as the generic on-screen message.
  Result<T> _fail<T>(AppFailure failure) {
    debugPrint('[Community] ${failure.runtimeType}: ${failure.message}');
    return Result.failure(failure);
  }
}
