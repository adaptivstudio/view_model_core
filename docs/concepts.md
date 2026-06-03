---
layout: default
title: Concepts
---

# Concepts

## Design philosophy

`view_model_core` is intentionally minimal. It provides **primitives** — the bare minimum wiring to connect Flutter widgets to ViewModel state — without prescribing how you structure your app, where you put your business logic, or how you handle dependency injection.

This is a deliberate trade-off:

- **No DI framework** — inject dependencies via constructors or your preferred DI solution
- **No routing** — use GoRouter, auto_route, or Navigator 2.0 — whatever fits
- **No code generation** — plain Dart classes, no build_runner or source_gen

If you need those, look at [flutter_bloc](https://pub.dev/packages/flutter_bloc), [riverpod](https://pub.dev/packages/riverpod), or [get_it](https://pub.dev/packages/get_it). If you want thin wiring and full control, keep reading.

---

## The ViewModel pattern

A `ViewModel` is a `ChangeNotifier` that owns the state and actions for a single feature surface. It sits between your business logic and your UI:

```
Repository / Service  →  ViewModel  →  Widget
```

The ViewModel:
- Holds mutable state (exposed via getters)
- Exposes actions (public methods)
- Calls `notifyListeners()` when state changes
- Does **not** know about Flutter widgets or BuildContext

The Widget:
- Reads state from the ViewModel
- Calls actions on user interaction
- Subscribes to changes via `ListenableBuilder` or `AnimatedBuilder`

This separation makes ViewModels trivially unit-testable — no widget tree required.

---

## Scoping and lifecycle

`ViewModelScope` manages the lifecycle of a ViewModel within the widget tree:

```
ViewModelScope.create
  ↓ (widget mounted)
ViewModel created
  ↓
Exposed to descendants via ViewModelProvider
  ↓ (widget unmounted)
ViewModel disposed
```

This ensures:
- Each feature surface gets its own ViewModel instance
- ViewModels are disposed when no longer needed
- No memory leaks from orphaned state

### When to use Scope vs Provider

| Scenario | Use |
|---|---|
| VM should live for the duration of a subtree | `ViewModelScope(create:)` |
| VM is constructed outside the widget tree (app-wide) | `ViewModelScope.value(viewModel:)` or `ViewModelProvider` |
| Multiple VMs at the same level | `MultiViewModelScope` |

---

## AsyncValue: explicit async state

Flutter widgets need to know whether data is loading, available, or errored. `AsyncValue<T>` makes this explicit at the type level:

```dart
// Instead of this:
User? _user;
bool _isLoading;
String? _error;

// Use this:
AsyncValue<User> _user;
```

The sealed class gives you exhaustive pattern matching:

```dart
vm.user.when(
  loading: () => ...,
  data: (user) => ...,
  error: (e, st) => ...,
);
```

If you add a new variant to `AsyncValue`, the compiler tells you every place that needs updating. No forgotten error states.

---

## Commands: reusable units of work

As ViewModels grow, action state (running, error, result) tends to leak into the data layer. Commands encapsulate a single async action with its own state, separate from the ViewModel's data state.

The key insight: commands are **reusable**. Multiple ViewModels can hold the same command type, or share the same instance.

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

Two ViewModels, same command type:

```dart
class ProfileViewModel extends ViewModel {
  ProfileViewModel(UserRepository repo) {
    loadUser = LoadUserCommand(repo);
  }
  late final LoadUserCommand loadUser;
}

class SettingsViewModel extends ViewModel {
  SettingsViewModel(UserRepository repo) {
    loadUser = LoadUserCommand(repo);
  }
  late final LoadUserCommand loadUser;
}
```

Same **instance** for globally coordinated state:

```dart
final logoutCommand = LogoutCommand(authService);

class SplashViewModel extends ViewModel {
  void init() => logoutCommand.addListener(_onLogout);
}
class SettingsViewModel extends ViewModel {
  void init() => logoutCommand.addListener(_onLogout);
}
```

Commands don't prescribe a state type. Use `AsyncValue<T>` when it fits, or bring your own sealed class. The `Command` base class only manages the running guard — everything else is yours.

---

## Event bus: decoupled communication

ViewModels sometimes need to react to events they don't own. For example, when a user logs out, ten different ViewModels might need to clear their local state.

The `EventBus` solves this without coupling ViewModels to each other:

```dart
// Publisher doesn't know who's listening
bus.emit(UserLoggedOut());

// Subscriber doesn't know who's publishing
bus.on<UserLoggedOut>().listen((_) => clearLocalState());
```

The bus is typed, so you get compile-time safety on both sides. Events are typically defined as a sealed class hierarchy for exhaustive matching.

---

## Testing strategy

Every primitive in `view_model_core` is designed for testability:

| Primitive | Testing approach |
|---|---|
| `ViewModel` | Pure Dart unit test — instantiate, call methods, verify state |
| `ViewModelScope` | Widget test with `ViewModelScope.value` to inject a mock VM |
| `ViewModelProvider` | Widget test — look up VM via `of()` or `read()` |
| `Command` | Unit test — instantiate, call `execute`, verify state transitions |
| `AsyncValue` | Unit test — create variants, pattern match, verify equality |
| `EventBus` | Unit test — emit events, verify subscribers receive them |

No special test utilities or mocking frameworks required.
