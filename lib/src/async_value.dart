import 'package:meta/meta.dart';

/// Represents the state of an asynchronous operation that may be loading,
/// have data, or have errored.
///
/// Mirrors the surface area the codebase already depends on (e.g. Riverpod's
/// [AsyncValue]): [when], [whenOrNull], [asData], [value], [isLoading],
/// [hasError], [error].
@immutable
sealed class AsyncValue<T> {
  const AsyncValue();

  /// Creates an [AsyncValue] in the loading state.
  const factory AsyncValue.loading() = AsyncLoading<T>;

  /// Creates an [AsyncValue] that holds [value].
  const factory AsyncValue.data(T value) = AsyncData<T>;

  /// Creates an [AsyncValue] that represents an error.
  const factory AsyncValue.error(Object error, StackTrace stackTrace) = AsyncError<T>;

  /// Whether this value is [AsyncLoading].
  bool get isLoading => this is AsyncLoading<T>;

  /// Whether this value is [AsyncError].
  bool get hasError => this is AsyncError<T>;

  /// The contained error, or `null` if this is not [AsyncError].
  Object? get error => switch (this) {
    AsyncError(:final error) => error,
    _ => null,
  };

  /// The contained stack trace, or `null` if this is not [AsyncError].
  StackTrace? get stackTrace => switch (this) {
    AsyncError(:final stackTrace) => stackTrace,
    _ => null,
  };

  /// The contained data, or `null` if this is not [AsyncData].
  T? get value => switch (this) {
    AsyncData(:final value) => value,
    _ => null,
  };

  /// The contained data, or `null` if this is not [AsyncData].
  ///
  /// Provided to match the shape of the upstream `AsyncValue` API.
  AsyncData<T>? get asData => switch (this) {
    AsyncData<T>(:final value) => AsyncData<T>(value),
    _ => null,
  };

  /// Pattern-matches on the three variants.
  R when<R>({
    required R Function() loading,
    required R Function(T data) data,
    required R Function(Object error, StackTrace stackTrace) error,
  }) {
    return switch (this) {
      AsyncLoading<T>() => loading(),
      AsyncData<T>(value: final v) => data(v),
      AsyncError<T>(error: final e, stackTrace: final st) => error(e, st),
    };
  }

  /// Like [when] but each branch may return `null`. The first non-null
  /// result is returned.
  R? whenOrNull<R>({
    R Function()? loading,
    R Function(T data)? data,
    R Function(Object error, StackTrace stackTrace)? error,
  }) {
    return switch (this) {
      AsyncLoading<T>() => loading?.call(),
      AsyncData<T>(value: final v) => data?.call(v),
      AsyncError<T>(error: final e, stackTrace: final st) => error?.call(e, st),
    };
  }

  @override
  bool operator ==(Object other) {
    return switch (this) {
      AsyncLoading<T>() => other is AsyncLoading<T>,
      AsyncData<T>(:final value) => other is AsyncData<T> && other.value == value,
      AsyncError<T>(:final error, :final stackTrace) =>
        other is AsyncError<T> && other.error == error && other.stackTrace == stackTrace,
    };
  }

  @override
  int get hashCode => switch (this) {
    AsyncLoading<T>() => 0,
    AsyncData<T>(:final value) => value.hashCode,
    AsyncError<T>(:final error, :final stackTrace) => Object.hash(error, stackTrace),
  };

  @override
  String toString() => switch (this) {
    AsyncLoading<T>() => 'AsyncValue.loading()',
    AsyncData<T>(:final value) => 'AsyncValue.data($value)',
    AsyncError<T>(:final error, :final stackTrace) => 'AsyncValue.error($error, $stackTrace)',
  };
}

/// Loading variant of [AsyncValue].
final class AsyncLoading<T> extends AsyncValue<T> {
  const AsyncLoading();
}

/// Data variant of [AsyncValue].
final class AsyncData<T> extends AsyncValue<T> {
  const AsyncData(this.value);
  @override
  final T value;
}

/// Error variant of [AsyncValue].
final class AsyncError<T> extends AsyncValue<T> {
  const AsyncError(this.error, this.stackTrace);
  @override
  final Object error;
  @override
  final StackTrace stackTrace;
}
