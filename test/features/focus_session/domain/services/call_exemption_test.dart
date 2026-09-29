import 'package:flutter_test/flutter_test.dart';
import 'package:untitled5/features/call_state/domain/entities/call_state.dart';
import 'package:untitled5/features/focus_session/domain/services/call_exemption.dart';

void main() {
  group('isCallExempt', () {
    test('none is not exempt', () {
      expect(isCallExempt(CallState.none), isFalse);
    });

    test('ringing is exempt', () {
      expect(isCallExempt(CallState.ringing), isTrue);
    });

    test('active is exempt', () {
      expect(isCallExempt(CallState.active), isTrue);
    });
  });
}
