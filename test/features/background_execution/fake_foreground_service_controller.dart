import 'package:untitled5/features/background_execution/domain/repositories/foreground_service_controller.dart';

/// Test double for [ForegroundServiceController] that records calls
/// instead of touching any real platform channel.
class FakeForegroundServiceController implements ForegroundServiceController {
  int startCount = 0;
  int stopCount = 0;

  @override
  Future<void> start() async => startCount++;

  @override
  Future<void> stop() async => stopCount++;
}
