import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/error/app_failure.dart';
import '../../../core/error/result.dart';
import '../../community/data/supabase_client_provider.dart';
import '../../push/domain/repositories/push_repository.dart';
import '../../session_history/data/repositories/pending_session_store.dart';
import '../domain/entities/account.dart';
import '../domain/repositories/auth_repository.dart';

/// Where the verification email sends the user after Supabase has confirmed
/// the account — a static page (hosting/email-verified) that tells them to
/// return to the app and sign in. Must be in the Supabase redirect allow list.
const emailVerificationRedirect = 'https://guard-40edf.web.app/email-verified';

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(
    this._clientProvider,
    this._pushRepository,
    this._pendingSessions,
  );

  final SupabaseClientProvider _clientProvider;
  final PushRepository _pushRepository;
  final PendingSessionStore _pendingSessions;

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
  Stream<Account> get signedInAccounts async* {
    final client = await _clientProvider.client();
    await for (final state in client.auth.onAuthStateChange) {
      final user = state.session?.user;
      if (state.event != AuthChangeEvent.signedIn ||
          user == null ||
          user.emailConfirmedAt == null) {
        continue;
      }
      yield await _loadAccount(client, user.id);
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
        emailRedirectTo: emailVerificationRedirect,
      );
      return const Result.success(null);
    } on AuthException catch (e) {
      return _fail(_authFailure(e));
    } catch (e) {
      return _fail(NetworkFailure('Could not reach the server: $e'));
    }
  }

  @override
  Future<Result<void>> resendVerification({required String email}) async {
    try {
      final client = await _clientProvider.client();
      await client.auth.resend(
        type: OtpType.signup,
        email: email,
        emailRedirectTo: emailVerificationRedirect,
      );
      return const Result.success(null);
    } on AuthException catch (e) {
      return _fail(_authFailure(e));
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
      return _fail(_authFailure(e));
    } on PostgrestException catch (e) {
      return _fail(UnexpectedFailure('Could not load your profile: ${e.message}'));
    } catch (e) {
      return _fail(NetworkFailure('Could not reach the server: $e'));
    }
  }

  @override
  Future<Result<void>> deleteAccount() async {
    try {
      final client = await _clientProvider.client();
      final response = await client.functions.invoke('delete-account');
      if (response.status != 200) {
        return _fail(
          UnexpectedFailure('Could not delete your account (status ${response.status}).'),
        );
      }
      await _pushRepository.unregisterDevice();
      await _pendingSessions.clear();
      await client.auth.signOut();
      return const Result.success(null);
    } catch (e) {
      return _fail(NetworkFailure('Could not reach the server: $e'));
    }
  }

  @override
  Future<Result<void>> signOut() async {
    try {
      // Best effort: a failed unregister must not leave the user signed in.
      await _pushRepository.unregisterDevice();
      // Sessions still waiting to upload belong to this account. The next
      // person to sign in on this device must not inherit them.
      await _pendingSessions.clear();
      final client = await _clientProvider.client();
      await client.auth.signOut();
      return const Result.success(null);
    } on AuthException catch (e) {
      return _fail(_authFailure(e));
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

  /// A plain-language reason for each error code Supabase returns, followed
  /// by the raw code and message so the exact cause is still visible.
  UnexpectedFailure _authFailure(AuthException e) {
    final reason = switch (e.code) {
      'invalid_credentials' => 'Email or password is incorrect.',
      'email_not_confirmed' =>
        'This email is not verified yet. Use "Send a new verification link".',
      'user_already_exists' =>
        'An account with this email already exists. Sign in instead.',
      'over_email_send_rate_limit' || 'email_rate_limit_exceeded' =>
        'Too many emails were sent. Wait a few minutes, then try again.',
      'over_request_rate_limit' =>
        'Too many attempts. Wait a minute, then try again.',
      'weak_password' => 'Password is too weak. Use at least 8 characters.',
      'user_banned' => 'This account has been deleted.',
      _ => 'Sign-in failed.',
    };
    return UnexpectedFailure(
      '$reason (${e.code ?? 'no code'}: ${e.message})',
    );
  }

  Result<T> _fail<T>(AppFailure failure) {
    debugPrint('[Auth] ${failure.runtimeType}: ${failure.message}');
    return Result.failure(failure);
  }
}
