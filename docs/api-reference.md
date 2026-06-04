---
layout: default
title: API Reference
---

# API Reference

## ViewModel

**File:** `lib/src/view_model.dart`

Abstract base class for all ViewModels. Extends `ChangeNotifier`.

```dart
abstract class ViewModel extends ChangeNotifier {
  ViewModel();
}
```

Subclasses own state and actions for a single feature surface. Call `notifyListeners()` to trigger rebuilds in listening widgets. Override `dispose()` to release subscriptions or resources.

---

## ViewModelProvider\<T\>

**File:** `lib/src/view_model_provider.dart`

`InheritedWidget` that exposes a `ViewModel` of type `T` to descendants.

```dart
class ViewModelProvider<T extends ViewModel> extends InheritedWidget {
  const ViewModelProvider({
    required this.viewModel,
    required super.child,
    super.key,
  });
```

### Static methods

| Method | Description |
|---|---|
| `ViewModelProvider.of<T>(context)` | Looks up the nearest `ViewModelProvider<T>` above `context`. Establishes an inheritance dependency, so the calling widget rebuilds when the VM notifies. Throws if not found. |
| `ViewModelProvider.read<T>(context)` | Reads the VM without establishing a dependency. Use inside callbacks (e.g. `onPressed`) where you don't want rebuilds. Throws if not found. |

---

## ViewModelScope\<T\>

**File:** `lib/src/view_model_scope.dart`

Widget that creates, exposes, and disposes a `ViewModel` for the lifetime of its child subtree.

```dart
class ViewModelScope<T extends ViewModel> extends StatefulWidget {
  const ViewModelScope({
    required this.create,
    required this.child,
    super.key,
  });

  const ViewModelScope.value({
    required T this.viewModel,
    required this.child,
    super.key,
  });
```

### Constructors

| Constructor | Description |
|---|---|
| `ViewModelScope(create:, child:)` | Creates a VM via `create` callback. The VM is disposed when the scope leaves the tree. |
| `ViewModelScope.value(viewModel:, child:)` | Wraps an existing VM (e.g. from a service locator or test). The VM is **not** disposed by the scope. |

---

## MultiViewModelScope

**File:** `lib/src/multi_view_model_scope.dart`

Scopes multiple ViewModels without deep nesting.

```dart
class MultiViewModelScope extends StatelessWidget {
  const MultiViewModelScope({
    required this.scopes,
    required this.child,
    super.key,
  });
```

### ViewModelEntry

Sealed class with two variants:

| Variant | Description |
|---|---|
| `ScopeCreate<T>(create)` | Creates a VM via `create` callback. Owned and disposed by the scope. |
| `ScopeValue<T>(viewModel)` | Re-exposes an existing VM. **Not** disposed by the scope. |

Entries in the `scopes` list are applied outermost-first (index 0 is the outermost scope).

---

## AsyncValue\<T\>

**File:** `lib/src/async_value.dart`

Sealed type representing the state of an asynchronous operation.

```dart
sealed class AsyncValue<T> {
  const AsyncValue.loading();
  const AsyncValue.data(T value);
  const AsyncValue.error(Object error, StackTrace stackTrace);
}
```

### Variants

| Variant | Fields |
|---|---|
| `AsyncLoading<T>` | (none) |
| `AsyncData<T>` | `value: T` |
| `AsyncError<T>` | `error: Object`, `stackTrace: StackTrace` |

### Properties

| Property | Type | Description |
|---|---|---|
| `isLoading` | `bool` | `true` if `AsyncLoading` |
| `hasError` | `bool` | `true` if `AsyncError` |
| `value` | `T?` | Data value, or `null` if not `AsyncData` |
| `error` | `Object?` | Error, or `null` if not `AsyncError` |
| `stackTrace` | `StackTrace?` | Stack trace, or `null` if not `AsyncError` |
| `asData` | `AsyncData<T>?` | Wraps value in `AsyncData` if present |

### Methods

| Method | Description |
|---|---|
| `when(loading:, data:, error:)` | Exhaustive pattern matching. All branches required. |
| `whenOrNull(loading:, data:, error:)` | Partial pattern matching. Returns the first non-null result. |

---

## Command\<S\>

**File:** `lib/src/command.dart`

Base class for reusable commands. A command is a `ValueNotifier` that wraps an async action with a running guard.

```dart
abstract class Command<S> extends ValueNotifier<S> {
  Command(super.initial);

  bool get running;
  Future<void> execute(Future<void> Function() action);
}
```

### Properties

| Property | Type | Description |
|---|---|---|
| `running` | `bool` | Whether the command is currently executing. |
| `value` | `S` | The current state (inherited from `ValueNotifier`). |

### Methods

| Method | Description |
|---|---|
| `execute(action)` | Runs `action`, guarding against concurrent calls. While `running` is `true`, subsequent calls are no-ops. Subclasses update `value` inside `action`. |

### Usage

Subclass `Command` with your own state type:

```dart
class LoadUserCommand extends Command<AsyncValue<User>> {
  LoadUserCommand(this._repo) : super(const AsyncValue.loading());
  final UserRepository _repo;

  Future<void> load(int id) => execute(() async {
    value = const AsyncValue.loading();
    value = AsyncValue.data(await _repo.fetch(id));
  });
}
```

Commands are reusable. Multiple ViewModels can hold the same command type, or share the same instance.

---

## Event

**File:** `lib/src/event_bus.dart`

Marker base class for events flowing through an `EventBus`.

```dart
abstract class Event {
  const Event();
}
```

Concrete events should extend `Event`, typically as a sealed class hierarchy for type-safe filtering.

---

## EventBus\<E\>

**File:** `lib/src/event_bus.dart`

Typed, broadcast event bus for decoupling cross-ViewModel signals.

```dart
class EventBus<E extends Event> {
  Stream<T> on<T extends E>();
  void emit(E event);
  Future<void> dispose();
}
```

| Method | Description |
|---|---|
| `on<T>()` | Returns a `Stream<T>` of events whose runtime type is `T` or a subtype. |
| `emit(event)` | Broadcasts `event` to all active subscribers. |
| `dispose()` | Closes the bus. Safe to call multiple times. |
