import 'package:flutter_test/flutter_test.dart';
import 'package:view_model_core/view_model_core.dart';

void main() {
  group('AsyncValue.loading', () {
    test('isLoading is true, hasError/value/error/asData are null/false', () {
      const value = AsyncValue<int>.loading();
      expect(value.isLoading, isTrue);
      expect(value.hasError, isFalse);
      expect(value.value, isNull);
      expect(value.error, isNull);
      expect(value.stackTrace, isNull);
      expect(value.asData, isNull);
    });
  });

  group('AsyncValue.data', () {
    test('exposes the value via getters and asData', () {
      const value = AsyncValue<int>.data(42);
      expect(value.isLoading, isFalse);
      expect(value.hasError, isFalse);
      expect(value.value, 42);
      expect(value.error, isNull);
      expect(value.asData, isNotNull);
      expect(value.asData!.value, 42);
    });

    test('value equality and hashCode include the contained data', () {
      expect(const AsyncValue<int>.data(1), const AsyncValue<int>.data(1));
      expect(const AsyncValue<int>.data(1).hashCode, const AsyncValue<int>.data(1).hashCode);
      expect(const AsyncValue<int>.data(1), isNot(const AsyncValue<int>.data(2)));
    });
  });

  group('AsyncValue.error', () {
    test('exposes error and stackTrace', () {
      final st = StackTrace.current;
      final value = AsyncValue<int>.error('boom', st);
      expect(value.isLoading, isFalse);
      expect(value.hasError, isTrue);
      expect(value.error, 'boom');
      expect(value.stackTrace, st);
      expect(value.value, isNull);
    });
  });

  group('AsyncValue.when', () {
    test('dispatches to the right branch', () {
      expect(const AsyncValue<int>.loading().when(loading: () => 'L', data: (v) => 'D$v', error: (e, _) => 'E$e'), 'L');
      expect(const AsyncValue<int>.data(7).when(loading: () => 'L', data: (v) => 'D$v', error: (e, _) => 'E$e'), 'D7');
      expect(
        AsyncValue<int>.error(
          'x',
          StackTrace.empty,
        ).when(loading: () => 'L', data: (v) => 'D$v', error: (e, _) => 'E$e'),
        'Ex',
      );
    });
  });

  group('AsyncValue.whenOrNull', () {
    test('returns null when the matching branch is omitted', () {
      expect(const AsyncValue<int>.loading().whenOrNull(data: (v) => v), isNull);
    });

    test('returns the first non-null branch value', () {
      expect(const AsyncValue<int>.data(9).whenOrNull(loading: () => 0, data: (v) => v + 1), 10);
      expect(AsyncValue<int>.error('x', StackTrace.empty).whenOrNull(data: (v) => v, error: (_, st) => -1), -1);
    });
  });
}
