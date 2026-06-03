# view_model_core

Bare-bone ViewModel primitives for Flutter apps.

## Why?

Most MVVM frameworks for Flutter come with opinionated layers — dependency injection, routing, code generation. `view_model_core` strips that away and gives you only the **wiring**: a `ViewModel` base class, scoped providers, async state representation, and a typed event bus. Build your architecture on top; we handle the plumbing.

## Features

| Primitive | Purpose |
|---|---|
| `ViewModel` | Abstract base class extending `ChangeNotifier`. Owns state and actions for a single feature surface. |
| `ViewModelScope` | Widget that creates, exposes, and disposes a `ViewModel` for the lifetime of its child subtree. |
| `ViewModelProvider` | `InheritedWidget` that makes a `ViewModel` available to descendants via `of<T>()` or `read<T>()`. |
| `MultiViewModelScope` | Scopes multiple ViewModels without deep nesting. |
| `Command<S>` | Reusable unit of async work with a running guard. Extend with your own state type. |
| `AsyncValue<T>` | Sealed type (`loading` / `data` / `error`) for representing async state. |
| `Event` / `EventBus<E>` | Typed, broadcast event bus for decoupling cross-ViewModel signals. |

## Getting started

Add the dependency:

```yaml
dependencies:
  view_model_core:
    git:
      url: https://github.com/adaptivstudio/view_model_core.git
```

## Usage

### Define a ViewModel

```dart
class CounterViewModel extends ViewModel {
  int _count = 0;
  int get count => _count;

  void increment() {
    _count++;
    notifyListeners();
  }
}
```

### Scope it to the widget tree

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

### Consume it in a widget

```dart
class CounterPage extends StatelessWidget {
  const CounterPage({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = ViewModelProvider.of<CounterViewModel>(context);
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) => Text('${vm.count}'),
    );
  }
}
```

### Async state

```dart
class ProfileViewModel extends ViewModel {
  AsyncValue<User> _user = const AsyncValue.loading();
  AsyncValue<User> get user => _user;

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

Then pattern-match in the UI:

```dart
vm.user.when(
  loading: () => CircularProgressIndicator(),
  data: (user) => Text(user.name),
  error: (e, _) => Text('Error: $e'),
);
```

### Cross-ViewModel events

```dart
sealed class AppEvent extends Event {}
class UserLoggedOut extends AppEvent {}

// Publisher
ViewModelProvider.read<AppViewModel>(context).bus.emit(UserLoggedOut());

// Subscriber (in another ViewModel)
bus.on<UserLoggedOut>().listen((_) => clearLocalState());
```

### Reusable commands

Commands encapsulate async work with a running guard. Bring your own state type — typically `AsyncValue<T>` or a custom sealed class:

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

Multiple ViewModels can hold the same command type:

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

Or share the same instance:

```dart
final logoutCommand = LogoutCommand(authService);

class SplashViewModel extends ViewModel {
  void init() => logoutCommand.addListener(_onLogout);
}
class SettingsViewModel extends ViewModel {
  void init() => logoutCommand.addListener(_onLogout);
}
```

Consume in the widget tree:

```dart
ValueListenableBuilder<AsyncValue<User>>(
  valueListenable: viewModel.loadUser,
  builder: (context, state, _) => state.when(
    loading: () => CircularProgressIndicator(),
    data: (user) => Text(user.name),
    error: (e, _) => Text('Error: $e'),
  ),
)
```

### Multiple ViewModels without nesting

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

## Documentation

Full documentation and API reference are available at the [GitHub Pages site](https://adaptivstudio.github.io/view_model_core/).

## Contributing

Contributions are welcome! To get started:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/my-feature`)
3. Commit your changes (`git commit -m 'Add my feature'`)
4. Push to the branch (`git push origin feature/my-feature`)
5. Open a Pull Request

Please ensure:

- Code follows the existing style (run `dart analyze` before submitting)
- All tests pass (`flutter test`)
- New features include tests
- Commit messages are clear and descriptive

## License

This project is licensed under the MIT License — see the [LICENSE](LICENSE) file for details.
