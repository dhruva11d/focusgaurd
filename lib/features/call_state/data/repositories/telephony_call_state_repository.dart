import 'dart:async';

import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/call_state.dart';
import '../../domain/repositories/call_state_repository.dart';

const _callStateChannel = EventChannel('focusguard/call_state');

/// [CallStateRepository] backed by the native `CallStateStreamHandler`
/// (see `android/.../CallStateStreamHandler.kt`) over an [EventChannel].
///
/// Requests `READ_PHONE_STATE` lazily, the first time [callState] is
/// listened to — not at app launch (spec §22) — and reports
/// [PermissionDeniedFailure] rather than throwing if it's refused, so
/// `FocusSessionCubit` can fail open (see its doc comment) instead of
/// crashing.
///
/// Raw event stream and permission-request are injected (defaulting to
/// the real platform channel / `permission_handler`) purely so this class
/// is unit testable without a device — same technique as
/// `SensorsPlusMotionSensorRepository`.
class TelephonyCallStateRepository implements CallStateRepository {
  TelephonyCallStateRepository({
    Stream<dynamic> Function()? rawEventStream,
    Future<bool> Function()? requestPermission,
  }) : _rawEventStream =
           rawEventStream ?? _callStateChannel.receiveBroadcastStream,
       _requestPermission = requestPermission ?? _requestReadPhoneState;

  final Stream<dynamic> Function() _rawEventStream;
  final Future<bool> Function() _requestPermission;

  @override
  late final Stream<Result<CallState>> callState = _observe();

  Stream<Result<CallState>> _observe() {
    late final StreamController<Result<CallState>> controller;
    StreamSubscription<dynamic>? subscription;

    controller = StreamController<Result<CallState>>.broadcast(
      onListen: () async {
        final bool granted;
        try {
          granted = await _requestPermission();
        } catch (error) {
          if (!controller.isClosed) {
            controller.add(
              Result.failure(
                CapabilityUnavailableFailure(
                  'Could not request call permission: $error',
                ),
              ),
            );
          }
          return;
        }

        if (!granted) {
          if (!controller.isClosed) {
            controller.add(
              const Result.failure(
                PermissionDeniedFailure('READ_PHONE_STATE was not granted.'),
              ),
            );
          }
          return;
        }

        subscription = _rawEventStream().listen(
          (event) {
            if (!controller.isClosed)
              controller.add(Result.success(_parse(event)));
          },
          onError: (Object error, StackTrace stackTrace) {
            if (!controller.isClosed) {
              controller.add(
                Result.failure(
                  CapabilityUnavailableFailure(
                    'Call state unavailable: $error',
                  ),
                ),
              );
            }
          },
        );
      },
      onCancel: () {
        subscription?.cancel();
        subscription = null;
      },
    );

    return controller.stream;
  }

  CallState _parse(dynamic event) {
    return switch (event) {
      'ringing' => CallState.ringing,
      'active' => CallState.active,
      _ => CallState.none,
    };
  }

  static Future<bool> _requestReadPhoneState() async {
    final status = await Permission.phone.request();
    return status.isGranted;
  }
}
