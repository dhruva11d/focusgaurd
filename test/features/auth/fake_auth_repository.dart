import 'package:untitled5/core/error/app_failure.dart';
import 'package:untitled5/core/error/result.dart';
import 'package:untitled5/features/auth/domain/entities/account.dart';
import 'package:untitled5/features/auth/domain/repositories/auth_repository.dart';

/// Test double for [AuthRepository]. [account] is who's "signed in" —
/// `null` means nobody is.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.account});

  Account? account;

  @override
  Future<Result<Account?>> currentAccount() async => Result.success(account);

  @override
  Future<Result<void>> register({
    required String email,
    required String password,
    required String displayName,
    required AccountRole role,
  }) async => const Result.success(null);

  @override
  Future<Result<Account>> signIn({
    required String email,
    required String password,
  }) async {
    final signedIn = account;
    if (signedIn == null) {
      return const Result.failure(UnexpectedFailure('Invalid credentials'));
    }
    return Result.success(signedIn);
  }

  @override
  Future<Result<void>> signOut() async {
    account = null;
    return const Result.success(null);
  }

  @override
  Future<Result<void>> deleteAccount() async {
    account = null;
    return const Result.success(null);
  }

  @override
  Future<Result<void>> resendVerification({required String email}) async =>
      const Result.success(null);

  @override
  Stream<Account> get signedInAccounts => const Stream.empty();
}
