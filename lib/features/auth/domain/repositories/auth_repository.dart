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

  /// Sends a fresh verification email for an account that hasn't been
  /// confirmed yet — used when the earlier link has expired.
  Future<Result<void>> resendVerification({required String email});

  /// Fails with a message asking the user to verify their email if the
  /// account exists but isn't confirmed yet.
  Future<Result<Account>> signIn({
    required String email,
    required String password,
  });

  Future<Result<void>> signOut();

  /// Deletes the signed-in account. Sign-in is blocked at once, and the data
  /// is purged after a 6-hour hold. Other members stop seeing the account
  /// without being notified.
  Future<Result<void>> deleteAccount();

  /// Emits each time a verified account becomes signed in while the app is
  /// running — including when an email verification link opens the app.
  Stream<Account> get signedInAccounts;
}
