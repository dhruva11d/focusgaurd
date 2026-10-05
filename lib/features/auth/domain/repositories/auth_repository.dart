import '../../../../core/error/result.dart';
import '../entities/account.dart';

/// Email/password accounts. Every user signs in once, at launch — nothing
/// in the app runs without an account, and the account is what owns the
/// user's session history and room memberships.
abstract class AuthRepository {
  /// The signed-in, email-verified account, or `null` if nobody is signed
  /// in. Never throws; a stale or unverified session counts as signed out.
  Future<Result<Account?>> currentAccount();

  /// Creates the account and sends a verification email. The profile row
  /// (display name and role) is created server-side from these values.
  Future<Result<void>> register({
    required String email,
    required String password,
    required String displayName,
    required AccountRole role,
  });

  /// Fails with a message asking the user to verify their email if the
  /// account exists but isn't confirmed yet.
  Future<Result<Account>> signIn({
    required String email,
    required String password,
  });

  Future<Result<void>> signOut();
}
