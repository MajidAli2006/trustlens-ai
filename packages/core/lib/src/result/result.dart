import '../failures/failure.dart';

/// A total, exception-free representation of an operation that either succeeds
/// with a value of type [S] or fails with an [F] (defaulting to [Failure]).
///
/// Domain and data layers return `Result`s instead of throwing, so the
/// presentation layer must handle both branches explicitly ([fold]). This keeps
/// error handling visible and typed rather than relying on silent `try/catch`.
sealed class Result<S, F extends Object> {
  const Result();

  /// A successful result carrying [value].
  const factory Result.ok(S value) = Ok<S, F>;

  /// A failed result carrying [failure].
  const factory Result.err(F failure) = Err<S, F>;

  bool get isOk => this is Ok<S, F>;
  bool get isErr => this is Err<S, F>;

  /// The success value, or `null` when this is an [Err].
  S? get valueOrNull => switch (this) {
    Ok<S, F>(:final value) => value,
    Err<S, F>() => null,
  };

  /// The failure, or `null` when this is an [Ok].
  F? get failureOrNull => switch (this) {
    Ok<S, F>() => null,
    Err<S, F>(:final failure) => failure,
  };

  /// Collapse both branches into a single value of type [T].
  T fold<T>(T Function(S value) onOk, T Function(F failure) onErr) {
    return switch (this) {
      Ok<S, F>(:final value) => onOk(value),
      Err<S, F>(:final failure) => onErr(failure),
    };
  }

  /// Transform the success value, preserving a failure unchanged.
  Result<T, F> map<T>(T Function(S value) transform) {
    return switch (this) {
      Ok<S, F>(:final value) => Ok<T, F>(transform(value)),
      Err<S, F>(:final failure) => Err<T, F>(failure),
    };
  }
}

final class Ok<S, F extends Object> extends Result<S, F> {
  const Ok(this.value);
  final S value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Ok<S, F> && other.value == value);

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'Ok($value)';
}

final class Err<S, F extends Object> extends Result<S, F> {
  const Err(this.failure);
  final F failure;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Err<S, F> && other.failure == failure);

  @override
  int get hashCode => failure.hashCode;

  @override
  String toString() => 'Err($failure)';
}
