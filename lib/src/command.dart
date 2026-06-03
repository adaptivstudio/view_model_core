import 'package:flutter/foundation.dart';

/// Base class for reusable commands.
///
/// A command is a self-contained unit of async work that tracks its own state.
/// Multiple ViewModels can hold the same command type — or the same instance —
/// to share behavior and state.
///
/// Subclass and bring your own state type:
/// ```dart
/// class LoadUserCommand extends Command<AsyncValue<User>> {
///   LoadUserCommand(this._repo) : super(const AsyncValue.loading());
///   final UserRepository _repo;
///
///   Future<void> load(int id) async => execute(() async {
///     value = const AsyncValue.loading();
///     value = AsyncValue.data(await _repo.fetch(id));
///   });
/// }
/// ```
///
/// The command exposes [running] so callers can guard against concurrent
/// execution, and [execute] automatically manages the running flag.
abstract class Command<S> extends ValueNotifier<S> {
  Command(super.initial);

  bool _running = false;

  /// Whether the command is currently executing.
  ///
  /// [execute] is a no-op while [running] is `true`, preventing
  /// duplicate invocations (e.g. rapid button taps).
  bool get running => _running;

  /// Execute [action], guarding against concurrent calls.
  ///
  /// While [running] is `true`, subsequent calls are silently ignored.
  /// Subclasses update [value] inside [action] to reflect the outcome.
  Future<void> execute(Future<void> Function() action) async {
    if (_running) return;
    _running = true;
    try {
      await action();
    } finally {
      _running = false;
    }
  }
}
