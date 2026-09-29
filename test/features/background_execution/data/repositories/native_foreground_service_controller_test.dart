import 'package:flutter_test/flutter_test.dart';
import 'package:untitled5/features/background_execution/data/repositories/native_foreground_service_controller.dart';

void main() {
  group('NativeForegroundServiceController', () {
    test('start() requests notification permission then invokes the "start" channel method', () async {
      var permissionRequested = false;
      final invokedMethods = <String>[];
      final controller = NativeForegroundServiceController(
        invokeChannelMethod: (method) async => invokedMethods.add(method),
        requestNotificationPermission: () async => permissionRequested = true,
      );

      await controller.start();

      expect(permissionRequested, isTrue);
      expect(invokedMethods, ['start']);
    });

    test('stop() invokes the "stop" channel method without touching permissions', () async {
      var permissionRequested = false;
      final invokedMethods = <String>[];
      final controller = NativeForegroundServiceController(
        invokeChannelMethod: (method) async => invokedMethods.add(method),
        requestNotificationPermission: () async => permissionRequested = true,
      );

      await controller.stop();

      expect(permissionRequested, isFalse);
      expect(invokedMethods, ['stop']);
    });

    test('start() still invokes the channel even if the permission request throws', () async {
      final invokedMethods = <String>[];
      final controller = NativeForegroundServiceController(
        invokeChannelMethod: (method) async => invokedMethods.add(method),
        requestNotificationPermission: () async => throw Exception('no notification plugin'),
      );

      await controller.start();

      expect(invokedMethods, ['start']);
    });

    test('start() never throws even if the channel call itself throws', () async {
      final controller = NativeForegroundServiceController(
        invokeChannelMethod: (method) async => throw Exception('platform channel unavailable'),
        requestNotificationPermission: () async {},
      );

      await expectLater(controller.start(), completes);
    });

    test('stop() never throws even if the channel call itself throws', () async {
      final controller = NativeForegroundServiceController(
        invokeChannelMethod: (method) async => throw Exception('platform channel unavailable'),
        requestNotificationPermission: () async {},
      );

      await expectLater(controller.stop(), completes);
    });
  });
}
