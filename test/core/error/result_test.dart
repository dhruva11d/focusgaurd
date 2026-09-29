import 'package:flutter_test/flutter_test.dart';
import 'package:untitled5/core/error/app_failure.dart';
import 'package:untitled5/core/error/result.dart';

void main() {
  group('Result', () {
    test('success reports isSuccess/isFailure correctly', () {
      const result = Result<int>.success(1);

      expect(result.isSuccess, isTrue);
      expect(result.isFailure, isFalse);
    });

    test('failure reports isSuccess/isFailure correctly', () {
      const result = Result<int>.failure(UnexpectedFailure('boom'));

      expect(result.isSuccess, isFalse);
      expect(result.isFailure, isTrue);
    });

    test('fold invokes onSuccess for a success', () {
      const result = Result<int>.success(42);

      final output = result.fold((value) => 'value:$value', (failure) => 'failure');

      expect(output, 'value:42');
    });

    test('fold invokes onFailure for a failure', () {
      const result = Result<int>.failure(StorageFailure('disk full'));

      final output = result.fold((value) => 'value:$value', (failure) => failure.message);

      expect(output, 'disk full');
    });

    test('map transforms a success value', () {
      const result = Result<int>.success(2);

      final mapped = result.map((value) => value * 10);

      expect(mapped, const Result<int>.success(20));
    });

    test('map leaves a failure untouched', () {
      const failure = UnexpectedFailure('nope');
      const result = Result<int>.failure(failure);

      final mapped = result.map((value) => value * 10);

      expect(mapped, const Result<int>.failure(failure));
    });

    test('two failures with the same message are equal', () {
      expect(
        const Result<int>.failure(UnexpectedFailure('same')),
        const Result<int>.failure(UnexpectedFailure('same')),
      );
    });
  });
}
