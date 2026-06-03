import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:view_model_core/view_model_core.dart';

void main() {
  group('Command', () {
    test('starts with the initial state and running is false', () {
      final command = _TestCommand(const _Idle());
      expect(command.value, const _Idle());
      expect(command.running, isFalse);
    });

    test('sets running to true while action is in progress', () async {
      final completer = Completer<void>();
      final command = _TestCommand(const _Idle());

      final future = command.execute(() => completer.future);
      expect(command.running, isTrue);

      completer.complete();
      await future;
      expect(command.running, isFalse);
    });

    test('updates value inside execute', () async {
      final command = _TestCommand(const _Idle());

      await command.execute(() async {
        command.value = const _Success(42);
      });

      expect(command.value, const _Success(42));
      expect(command.running, isFalse);
    });

    test('ignores concurrent execute calls while running', () async {
      final completer = Completer<void>();
      final command = _TestCommand(const _Idle());

      final first = command.execute(() async {
        command.value = const _Success(1);
        await completer.future;
      });

      // Second call should be a no-op.
      await command.execute(() async {
        command.value = const _Success(999);
      });

      completer.complete();
      await first;

      // Value should be from the first call, not the second.
      expect(command.value, const _Success(1));
    });

    test('resets running even if action throws', () async {
      final command = _TestCommand(const _Idle());

      await command.execute(() async {
        throw Exception('boom');
      }).catchError((_) {});

      expect(command.running, isFalse);
    });

    test('notifies listeners when value changes', () {
      final command = _TestCommand(const _Idle());
      final values = <_TestState>[];
      command.addListener(() => values.add(command.value));

      command.value = const _Success(1);
      command.value = const _Success(2);

      expect(values, [const _Success(1), const _Success(2)]);
    });

    test('works with AsyncValue as state', () async {
      final command = _AsyncCommand();

      expect(command.value, const AsyncValue<int>.loading());

      await command.load(42);
      expect(command.value, const AsyncValue<int>.data(42));
    });

    test('AsyncValue command handles errors', () async {
      final command = _FailingCommand();

      await command.run();
      expect(command.value, isA<AsyncError<int>>());
    });

    test('command can be shared across instances', () async {
      final shared = _TestCommand(const _Idle());
      final vm1 = _SharedViewModel(shared);
      final vm2 = _SharedViewModel(shared);

      await shared.execute(() async {
        shared.value = const _Success(7);
      });

      expect(vm1.command.value, const _Success(7));
      expect(vm2.command.value, const _Success(7));
      identical(vm1.command, vm2.command);
    });
  });
}

// ── Test helpers ────────────────────────────────────────

sealed class _TestState {
  const _TestState();
}

class _Idle extends _TestState {
  const _Idle();
}

class _Success extends _TestState {
  const _Success(this.value);
  final int value;
}

class _TestCommand extends Command<_TestState> {
  _TestCommand(super.initial);
}

class _AsyncCommand extends Command<AsyncValue<int>> {
  _AsyncCommand() : super(const AsyncValue.loading());

  Future<void> load(int id) => execute(() async {
    value = const AsyncValue.loading();
    value = AsyncValue.data(id);
  });
}

class _FailingCommand extends Command<AsyncValue<int>> {
  _FailingCommand() : super(const AsyncValue.loading());

  Future<void> run() => execute(() async {
    try {
      throw Exception('boom');
    } catch (e, st) {
      value = AsyncValue.error(e, st);
    }
  });
}

class _SharedViewModel {
  _SharedViewModel(this.command);
  final Command<_TestState> command;
}
