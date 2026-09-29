import 'package:flutter_test/flutter_test.dart';
import 'package:untitled5/features/focus_session/domain/services/focus_violation_evaluator.dart';
import 'package:untitled5/features/physical_state/domain/entities/physical_state.dart';

void main() {
  group('isFocusViolation', () {
    test('pickupCandidate is a violation', () {
      expect(isFocusViolation(PhysicalState.pickupCandidate), isTrue);
    });

    test('faceUp is a violation', () {
      expect(isFocusViolation(PhysicalState.faceUp), isTrue);
    });

    test('faceDown is not a violation', () {
      expect(isFocusViolation(PhysicalState.faceDown), isFalse);
    });

    test('moving alone (not yet a pickup candidate) is not a violation', () {
      expect(isFocusViolation(PhysicalState.moving), isFalse);
    });

    test('placedDown is not a violation', () {
      expect(isFocusViolation(PhysicalState.placedDown), isFalse);
    });

    test('stable is not a violation', () {
      expect(isFocusViolation(PhysicalState.stable), isFalse);
    });

    test('unknown is not a violation', () {
      expect(isFocusViolation(PhysicalState.unknown), isFalse);
    });
  });
}
