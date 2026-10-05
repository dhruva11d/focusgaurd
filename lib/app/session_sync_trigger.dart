import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';

import '../features/session_history/domain/repositories/session_history_repository.dart';
import 'di/injector.dart';

/// Uploads sessions finished offline whenever the app is open and can
/// reach the server: at launch, when it returns to the foreground, and when
/// connectivity comes back. It does nothing while the app is closed.
class SessionSyncTrigger with WidgetsBindingObserver {
  StreamSubscription<List<ConnectivityResult>>? _connectivity;

  void start() {
    WidgetsBinding.instance.addObserver(this);
    _connectivity = Connectivity().onConnectivityChanged.listen((results) {
      if (!results.contains(ConnectivityResult.none)) {
        _sync();
      }
    });
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _sync();
    }
  }

  void _sync() {
    unawaited(sl<SessionHistoryRepository>().syncPending());
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _connectivity?.cancel();
  }
}
