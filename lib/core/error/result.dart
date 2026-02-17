import 'package:hungry_path/core/error/app_errors.dart';

sealed class Result<T> {
  const Result();

  bool get isSuccess => this is Success<T>;
  bool get isFailure => this is Failure<T>;

  T? get valueOrNull => switch (this) {
        Success(:final value) => value,
        Failure() => null,
      };

  AppError? get errorOrNull => switch (this) {
        Success() => null,
        Failure(:final error) => error,
      };

  R fold<R>({
    required R Function(T value) onSuccess,
    required R Function(AppError error) onFailure,
  }) =>
      switch (this) {
        Success(:final value) => onSuccess(value),
        Failure(:final error) => onFailure(error),
      };

  Result<R> map<R>(R Function(T value) transform) => switch (this) {
        Success(:final value) => Success(transform(value)),
        Failure(:final error) => Failure(error),
      };

  Future<Result<R>> mapAsync<R>(Future<R> Function(T value) transform) async =>
      switch (this) {
        Success(:final value) => Success(await transform(value)),
        Failure(:final error) => Failure(error),
      };

  T getOrElse(T Function() orElse) => switch (this) {
        Success(:final value) => value,
        Failure() => orElse(),
      };

  T getOrThrow() => switch (this) {
        Success(:final value) => value,
        Failure(:final error) => throw error,
      };
}

final class Success<T> extends Result<T> {
  const Success(this.value);
  final T value;

  @override
  String toString() => 'Success($value)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Success<T> && value == other.value);

  @override
  int get hashCode => value.hashCode;
}

final class Failure<T> extends Result<T> {
  const Failure(this.error);
  final AppError error;

  @override
  String toString() => 'Failure($error)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Failure<T> && error == other.error);

  @override
  int get hashCode => error.hashCode;
}

extension ResultExtensions<T> on Future<T> {
  Future<Result<T>> toResult() async {
    try {
      return Success(await this);
    } on AppError catch (e) {
      return Failure(e);
      // ignore: avoid_catches_without_on_clauses
    } catch (e, st) {
      return Failure(UnknownError(originalError: e, stackTrace: st));
    }
  }
}

Future<Result<T>> runCatching<T>(Future<T> Function() block) async {
  try {
    return Success(await block());
  } on AppError catch (e) {
    return Failure(e);
    // ignore: avoid_catches_without_on_clauses
  } catch (e, st) {
    return Failure(UnknownError(originalError: e, stackTrace: st));
  }
}
