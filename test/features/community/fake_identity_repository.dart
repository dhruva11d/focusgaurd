import 'package:untitled5/core/error/result.dart';
import 'package:untitled5/features/community/domain/repositories/identity_repository.dart';

/// Test double for [IdentityRepository].
class FakeIdentityRepository implements IdentityRepository {
  Result<String> Function(String displayName)? ensureIdentityResult;
  String? lastDisplayName;
  int ensureIdentityCallCount = 0;

  @override
  Future<Result<String>> ensureIdentity(String displayName) async {
    ensureIdentityCallCount++;
    lastDisplayName = displayName;
    return ensureIdentityResult?.call(displayName) ?? const Result.success('fake-user-id');
  }
}
