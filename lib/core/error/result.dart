import 'package:equatable/equatable.dart';

import 'app_failure.dart';

/// The outcome of an operation that can fail in an expected way.
///
/// Used at every repository/service boundary (sensors, telephony, storage,
/// audio) instead of throwing, so the domain/application layer is forced
/// to handle failure explicitly rather than relying on try/catch discipline
/// at every call site. Pattern-match with a `switch` over the sealed
/// subtypes, or use [fold]/[map] for the common cases.
sealed class Result<T> extends Equatable {
  const Result();

  const factory Result.success(T value) = Success<T>;
  const factory Result.failure(AppFailure failure) = Failure<T>;

  bool get isSuccess => this is Success<T>;
  bool get isFailure => this is Failure<T>;

  /// Collapses the result into a single value, handling both branches.
  R fold<R>(
    R Function(T value) onSuccess,
    R Function(AppFailure failure) onFailure,
  ) {
    return switch (this) {
      Success<T>(:final value) => onSuccess(value),
      Failure<T>(:final failure) => onFailure(failure),
    };
  }

  /// Transforms the success value, leaving a failure untouched.
  Result<R> map<R>(R Function(T value) transform) {
    return switch (this) {
      Success<T>(:final value) => Result.success(transform(value)),
      Failure<T>(:final failure) => Result.failure(failure),
    };
  }
}

final class Success<T> extends Result<T> {
  const Success(this.value);

  final T value;

  @override
  List<Object?> get props => [value];
}

final class Failure<T> extends Result<T> {
  const Failure(this.failure);

  final AppFailure failure;

  @override
  List<Object?> get props => [failure];
}
