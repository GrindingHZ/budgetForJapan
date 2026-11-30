import 'failure.dart';

/// The outcome of a use case: a value or a [Failure].
sealed class Result<T> {
  const Result();

  bool get isOk => this is Ok<T>;

  /// The value, or null for an error.
  T? get valueOrNull => switch (this) {
    Ok<T>(:final value) => value,
    Err<T>() => null,
  };

  Failure? get failureOrNull => switch (this) {
    Ok<T>() => null,
    Err<T>(:final failure) => failure,
  };

  R fold<R>(R Function(T value) ok, R Function(Failure failure) err) =>
      switch (this) {
        Ok<T>(:final value) => ok(value),
        Err<T>(:final failure) => err(failure),
      };

  /// Runs [action]; a thrown [Failure] becomes [Err], any other error an
  /// [UnexpectedFailure].
  static Future<Result<T>> guard<T>(Future<T> Function() action) async {
    try {
      return Ok(await action());
    } on Failure catch (f) {
      return Err(f);
    } catch (e) {
      return Err(UnexpectedFailure(e.runtimeType.toString()));
    }
  }
}

final class Ok<T> extends Result<T> {
  const Ok(this.value);

  final T value;
}

final class Err<T> extends Result<T> {
  const Err(this.failure);

  final Failure failure;
}
