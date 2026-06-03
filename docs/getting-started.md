---
layout: default
title: Getting Started
---

# Getting Started

## Installation

Add `view_model_core` to your `pubspec.yaml`:

```yaml
dependencies:
  view_model_core:
    git:
      url: https://github.com/adaptivstudio/view_model_core.git
```

Then run:

```bash
flutter pub get
```

---

## Core workflow

### 1. Define a ViewModel

A `ViewModel` is a `ChangeNotifier` that owns the state and actions for a single feature surface.

```dart
import 'package:view_model_core/view_model_core.dart';

class CounterViewModel extends ViewModel {
  int _count = 0;
  int get count => _count;

  void increment() {
    _count++;
    notifyListeners();
  }

  void decrement() {
    _count--;
    notifyListeners();
  }
}
```

### 2. Scope it to the widget tree

`ViewModelScope` creates, exposes, and disposes a `ViewModel` for the lifetime of its child subtree.

```dart
class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ViewModelScope<CounterViewModel>(
      create: () => CounterViewModel(),
      child: const CounterPage(),
    );
  }
}
```

### 3. Consume it in a widget

Use `ViewModelProvider.of<T>()` to look up the ViewModel. Widgets that call `of()` rebuild when the VM calls `notifyListeners()`.

```dart
class CounterPage extends StatelessWidget {
  const CounterPage({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = ViewModelProvider.of<CounterViewModel>(context);
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        return Row(
          children: [
            Text('${vm.count}'),
            IconButton(
              onPressed: vm.increment,
              icon: const Icon(Icons.add),
            ),
          ],
        );
      },
    );
  }
}
```

Use `ViewModelProvider.read<T>()` inside callbacks where you don't want to establish a rebuild dependency:

```dart
onPressed: () => ViewModelProvider.read<CounterViewModel>(context).increment(),
```

---

## Async state with AsyncValue

`AsyncValue<T>` is a sealed type that represents loading, data, or error states.

```dart
class ProfileViewModel extends ViewModel {
  AsyncValue<User> _user = const AsyncValue.loading();
  AsyncValue<User> get user => _user;

  final UserRepository _repository;

  ProfileViewModel(this._repository);

  Future<void> loadUser() async {
    _user = const AsyncValue.loading();
    notifyListeners();

    try {
      final user = await _repository.fetchUser();
      _user = AsyncValue.data(user);
    } catch (e, st) {
      _user = AsyncValue.error(e, st);
    }
    notifyListeners();
  }
}
```

Pattern-match on the UI side:

```dart
vm.user.when(
  loading: () => const CircularProgressIndicator(),
  data: (user) => Text(user.name),
  error: (e, _) => Text('Error: $e'),
);
```

Or use `whenOrNull` for partial handling:

```dart
vm.user.whenOrNull(
  data: (user) => Text(user.name),
);
```

---

## Reusable commands

A `Command<S>` is a `ValueNotifier` that wraps an async action with a running guard. Bring your own state type — the package doesn't prescribe one.

### Defining a command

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

The `execute` method:
- Is a no-op while `running` is `true` (prevents double-taps)
- Sets `running = true` while the action is in progress
- Sets `running = false` when the action completes (success or failure)

### Using commands in ViewModels

```dart
class ProfileViewModel extends ViewModel {
  ProfileViewModel(this._repo) {
    loadUser = LoadUserCommand(_repo);
  }

  final UserRepository _repo;
  late final LoadUserCommand loadUser;
}
```

### Sharing commands across ViewModels

Commands are reusable by design. Multiple ViewModels can hold the same command type:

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

Or share the same **instance** for globally coordinated state:

```dart
final logoutCommand = LogoutCommand(authService);

class SplashViewModel extends ViewModel {
  void init() => logoutCommand.addListener(_onLogout);
}

class SettingsViewModel extends ViewModel {
  void init() => logoutCommand.addListener(_onLogout);
}
```

### Consuming commands in the UI

Since commands are `ValueNotifier`s, use `ValueListenableBuilder`:

```dart
ValueListenableBuilder<AsyncValue<User>>(
  valueListenable: viewModel.loadUser,
  builder: (context, state, _) => state.when(
    loading: () => const CircularProgressIndicator(),
    data: (user) => Text(user.name),
    error: (e, _) => Text('Error: $e'),
  ),
)
```

### Custom state types

When `AsyncValue` doesn't fit, bring your own sealed class:

```dart
sealed class SyncState {
  const SyncState();
}

final class SyncIdle extends SyncState {
  const SyncIdle();
}

final class SyncPushing extends SyncState {
  const SyncPushing();
}

final class SyncPulling extends SyncState {
  const SyncPulling();
}

final class SyncDone extends SyncState {
  const SyncDone();
}

class SyncCommand extends Command<SyncState> {
  SyncCommand(this._service) : super(const SyncIdle());

  final SyncService _service;

  Future<void> sync() => execute(() async {
    value = const SyncPushing();
    await _service.push();
    value = const SyncPulling();
    await _service.pull();
    value = const SyncDone();
  });
}
```

---

## Cross-ViewModel events with EventBus

The `EventBus` decouples ViewModels that need to react to signals from other ViewModels.

```dart
// Define events
sealed class AppEvent extends Event {}
class UserLoggedOut extends AppEvent {}
class ThemeChanged extends AppEvent {
  ThemeChanged(this.isDark);
  final bool isDark;
}
```

```dart
// In a ViewModel
class AuthViewModel extends ViewModel {
  final EventBus<AppEvent> bus;

  AuthViewModel(this.bus);

  void logout() {
    // ... perform logout
    bus.emit(UserLoggedOut());
  }
}
```

```dart
// In another ViewModel
class SettingsViewModel extends ViewModel {
  SettingsViewModel(EventBus<AppEvent> bus) {
    bus.on<UserLoggedOut>().listen((_) => resetLocalState());
    bus.on<ThemeChanged>().listen((event) => applyTheme(event.isDark));
  }
}
```

---

## Scoping multiple ViewModels

Use `MultiViewModelScope` to provide several ViewModels without deep nesting:

```dart
MultiViewModelScope(
  scopes: [
    ScopeValue<CurrentUserViewModel>(locator<CurrentUserViewModel>()),
    ScopeCreate<RealtimeViewModel>(() => RealtimeViewModel()),
    ScopeCreate<RequestsViewModel>(() => RequestsViewModel()),
  ],
  child: const Dashboard(),
)
```

- `ScopeCreate<T>` — creates and **owns** a new VM (disposed on unmount).
- `ScopeValue<T>` — re-exposes an existing VM without taking ownership.

Entries are applied outermost-first, so VMs declared earlier can be read by VMs declared later via `ViewModelProvider.read<T>()` inside their `create` callbacks.

---

## Testing

For testing, inject a pre-built ViewModel using `ViewModelScope.value`:

```dart
testWidgets('increments counter', (tester) async {
  final vm = CounterViewModel();

  await tester.pumpWidget(
    MaterialApp(
      home: ViewModelScope<CounterViewModel>.value(
        viewModel: vm,
        child: const CounterPage(),
      ),
    ),
  );

  await tester.tap(find.byIcon(Icons.add));
  expect(vm.count, 1);
});
```
