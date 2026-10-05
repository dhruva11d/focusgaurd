import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/error/app_failure.dart';
import '../../../core/error/result.dart';
import '../../community/data/supabase_client_provider.dart';
import '../../push/domain/repositories/push_repository.dart';
import '../domain/entities/account.dart';
import '../domain/repositories/auth_repository.dart';

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._clientProvider, this._pushRepository);

  final SupabaseClientProvider _clientProvider;
  final PushRepository _pushRepository;

  @override
  Future<Result<Account?>> currentAccount() async {
    try {
      final client = await _clientProvider.client();
      final user = client.auth.currentUser;
      if (user == null || user.emailConfirmedAt == null) {
        return const Result.success(null);
      }
      return Result.success(await _loadAccount(client, user.id));
    } on AuthException catch (e) {
      return _fail(UnexpectedFailure('Could not restore your session: ${e.message}'));
    } on PostgrestException catch (e) {
      return _fail(UnexpectedFailure('Could not load your profile: ${e.message}'));
    } catch (e) {
      return _fail(NetworkFailure('Could not reach the server: $e'));
    }
  }

  @override
  Future<Result<void>> register({
    required String email,
    required String password,
    required String displayName,
    required AccountRole role,
  }) async {
    try {
      final client = await _clientProvider.client();
      await client.auth.signUp(
        email: email,
        password: password,
        data: {'display_name': displayName, 'role': role.name},
      );
      return const Result.success(null);
    } on AuthException catch (e) {
      return _fail(UnexpectedFailure(e.message));
    } catch (e) {
      return _fail(NetworkFailure('Could not reach the server: $e'));
    }
  }

  @override
  Future<Result<Account>> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final client = await _clientProvider.client();
      final response = await client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      final user = response.user;
      if (user == null) {
        return _fail(const UnexpectedFailure('Sign-in returned no account'));
      }
      if (user.emailConfirmedAt == null) {
        await client.auth.signOut();
        return _fail(
          const UnexpectedFailure(
            'Please verify your email, then sign in again.',
          ),
        );
      }
      return Result.success(await _loadAccount(client, user.id));
    } on AuthException catch (e) {
      return _fail(UnexpectedFailure(e.message));
    } on PostgrestException catch (e) {
      return _fail(UnexpectedFailure('Could not load your profile: ${e.message}'));
    } catch (e) {
      return _fail(NetworkFailure('Could not reach the server: $e'));
    }
  }

  @override
  Future<Result<void>> signOut() async {
    try {
      // Best effort: a failed unregister must not leave the user signed in.
      await _pushRepository.unregisterDevice();
      final client = await _clientProvider.client();
      await client.auth.signOut();
      return const Result.success(null);
    } on AuthException catch (e) {
      return _fail(UnexpectedFailure(e.message));
    } catch (e) {
      return _fail(NetworkFailure('Could not reach the server: $e'));
    }
  }

  Future<Account> _loadAccount(SupabaseClient client, String userId) async {
    final row = await client
        .from('profiles')
        .select('id, display_name, role')
        .eq('id', userId)
        .single();
    return Account(
      id: row['id'] as String,
      displayName: row['display_name'] as String,
      role: row['role'] == 'host' ? AccountRole.host : AccountRole.general,
    );
  }

  Result<T> _fail<T>(AppFailure failure) {
    debugPrint('[Auth] ${failure.runtimeType}: ${failure.message}');
    return Result.failure(failure);
  }
}
