import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:untitled5/core/error/app_failure.dart';
import 'package:untitled5/core/error/result.dart';
import 'package:untitled5/features/call_state/data/repositories/telephony_call_state_repository.dart';
import 'package:untitled5/features/call_state/domain/entities/call_state.dart';

void main() {
  group('TelephonyCallStateRepository', () {
    test('reports PermissionDeniedFailure and never touches the raw stream when permission is refused', () async {
      var rawStreamRequested = false;
      final repository = TelephonyCallStateRepository(
        rawEventStream: () {
          rawStreamRequested = true;
          return const Stream.empty();
        },
        requestPermission: () async => false,
      );

      final results = <Result<CallState>>[];
      final subscription = repository.callState.listen(results.add);
      addTearDown(subscription.cancel);
      await Future<void>.delayed(Duration.zero);

      expect(results, hasLength(1));
      expect(results.single.fold((_) => null, (failure) => failure), isA<PermissionDeniedFailure>());
      expect(rawStreamRequested, isFalse);
    });

    test('maps raw events to the right CallState once permission is granted', () async {
      final rawController = StreamController<String>();
      addTearDown(rawController.close);
      final repository = TelephonyCallStateRepository(
        rawEventStream: () => rawController.stream,
        requestPermission: () async => true,
      );

      final results = <Result<CallState>>[];
      final subscription = repository.callState.listen(results.add);
      addTearDown(subscription.cancel);
      await Future<void>.delayed(Duration.zero);

      rawController.add('ringing');
      rawController.add('active');
      rawController.add('none');
      await Future<void>.delayed(Duration.zero);

      expect(results.map((r) => r.fold((s) => s, (_) => null)), [
        CallState.ringing,
        CallState.active,
        CallState.none,
      ]);
    });

    test('an unrecognized raw event value maps to CallState.none rather than throwing', () async {
      final rawController = StreamController<String>();
      addTearDown(rawController.close);
      final repository = TelephonyCallStateRepository(
        rawEventStream: () => rawController.stream,
        requestPermission: () async => true,
      );

      final results = <Result<CallState>>[];
      final subscription = repository.callState.listen(results.add);
      addTearDown(subscription.cancel);
      await Future<void>.delayed(Duration.zero);

      rawController.add('something-unexpected');
      await Future<void>.delayed(Duration.zero);

      expect(results.single.fold((s) => s, (_) => null), CallState.none);
    });

    test('a raw stream error is reported as CapabilityUnavailableFailure', () async {
      final rawController = StreamController<String>();
      addTearDown(rawController.close);
      final repository = TelephonyCallStateRepository(
        rawEventStream: () => rawController.stream,
        requestPermission: () async => true,
      );

      final results = <Result<CallState>>[];
      final subscription = repository.callState.listen(results.add);
      addTearDown(subscription.cancel);
      await Future<void>.delayed(Duration.zero);

      rawController.addError('platform channel exploded');
      await Future<void>.delayed(Duration.zero);

      expect(results.single.fold((_) => null, (failure) => failure), isA<CapabilityUnavailableFailure>());
    });

    test('a permission-request that throws is reported as a failure, not an unhandled exception', () async {
      final repository = TelephonyCallStateRepository(
        rawEventStream: () => const Stream.empty(),
        requestPermission: () async => throw Exception('platform not available'),
      );

      final results = <Result<CallState>>[];
      final subscription = repository.callState.listen(results.add);
      addTearDown(subscription.cancel);
      await Future<void>.delayed(Duration.zero);

      expect(results.single.isFailure, isTrue);
    });

    test('cancels the underlying subscription when the last listener cancels', () async {
      final rawController = StreamController<String>();
      addTearDown(rawController.close);
      final repository = TelephonyCallStateRepository(
        rawEventStream: () => rawController.stream,
        requestPermission: () async => true,
      );

      final subscription = repository.callState.listen((_) {});
      await Future<void>.delayed(Duration.zero);
      expect(rawController.hasListener, isTrue);

      await subscription.cancel();
      expect(rawController.hasListener, isFalse);
    });
  });
}
