import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/error/result.dart';
import '../../../community/data/supabase_client_provider.dart';
import '../../domain/repositories/push_repository.dart';

class FirebasePushRepository implements PushRepository {
  FirebasePushRepository(this._clientProvider);

  final SupabaseClientProvider _clientProvider;
  StreamSubscription<String>? _refreshSubscription;

  @override
  Future<Result<void>> registerDevice() async {
    try {
      final messaging = FirebaseMessaging.instance;
      final permission = await messaging.requestPermission();
      if (permission.authorizationStatus == AuthorizationStatus.denied) {
        return _fail(
          const PermissionDeniedFailure(
            'Notifications are off, so you won\'t hear when a session starts.',
          ),
        );
      }

      final token = await messaging.getToken();
      if (token == null) {
        return _fail(const UnexpectedFailure('This device has no push token'));
      }
      await _store(token);

      // A rotated token would otherwise silently stop reaching this device.
      _refreshSubscription ??= messaging.onTokenRefresh.listen((fresh) {
        _store(fresh).catchError(
          (Object e) => debugPrint('[Push] token refresh not saved: $e'),
        );
      });
      return const Result.success(null);
    } on FirebaseException catch (e) {
      return _fail(UnexpectedFailure('Push setup failed: ${e.message}'));
    } catch (e) {
      return _fail(NetworkFailure('Could not register for notifications: $e'));
    }
  }

  @override
  Future<Result<void>> unregisterDevice() async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null) return const Result.success(null);
      final client = await _clientProvider.client();
      await client.rpc('unregister_device_token', params: {'p_token': token});
      return const Result.success(null);
    } catch (e) {
      return _fail(NetworkFailure('Could not unregister this device: $e'));
    }
  }

  Future<void> _store(String token) async {
    final client = await _clientProvider.client();
    await client.rpc('register_device_token', params: {'p_token': token});
  }

  Result<T> _fail<T>(AppFailure failure) {
    debugPrint('[Push] ${failure.runtimeType}: ${failure.message}');
    return Result.failure(failure);
  }
}
