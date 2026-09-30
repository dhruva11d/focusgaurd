import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../domain/repositories/foreground_service_controller.dart';

const _channel = MethodChannel('focusguard/foreground_service');

/// [ForegroundServiceController] backed by `FocusMonitoringService`
/// (see `android/.../FocusMonitoringService.kt`) over a [MethodChannel].
///
/// Like [AlarmPlayer], this never throws: starting/stopping a background
/// keep-alive service is best-effort infrastructure, not something that
/// should be able to break session start/end if it fails. Errors are
/// swallowed after the attempt, mirroring `AlarmPlayer`'s precedent for
/// "best-effort infra with no failure-reporting UI yet" — contrast with
/// `MotionSensorRepository`/`CallStateRepository`, whose failures *do*
/// matter to session logic and are reported via [Result].
///
/// The `POST_NOTIFICATIONS` request and the platform-channel invocation
/// are injected (defaulting to the real `permission_handler` call and the
/// real channel) purely so this class is unit testable without a device —
/// same technique used throughout this project's other platform-backed
/// repositories.
class NativeForegroundServiceController implements ForegroundServiceController {
  NativeForegroundServiceController({
    Future<void> Function(String method)? invokeChannelMethod,
    Future<void> Function()? requestNotificationPermission,
  }) : _invokeChannelMethod = invokeChannelMethod ?? _channel.invokeMethod,
       _requestNotificationPermission =
           requestNotificationPermission ?? _requestPostNotifications;

  final Future<void> Function(String method) _invokeChannelMethod;
  final Future<void> Function() _requestNotificationPermission;

  @override
  Future<void> start() async {
    try {
      // Best-effort: even if this is denied, the service still runs and
      // still keeps the process alive — only the visible notification is
      // lost (see this class's doc comment and FocusMonitoringService.kt).
      await _requestNotificationPermission();
    } catch (_) {
      // Ignore — proceed to start the service regardless.
    }
    try {
      await _invokeChannelMethod('start');
    } catch (_) {
      // Ignore — see class doc comment on why this never throws.
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _invokeChannelMethod('stop');
    } catch (_) {
      // Ignore.
    }
  }

  static Future<void> _requestPostNotifications() async {
    await Permission.notification.request();
  }
}
