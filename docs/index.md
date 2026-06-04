---
layout: default
title: Home
---

# view_model_core

**Minimal ViewModel primitives for Flutter apps.**

---

## Why?

Most MVVM frameworks for Flutter come with opinionated layers: dependency injection, routing, code generation. `view_model_core` strips that away and gives you only the **wiring**: a `ViewModel` base class, scoped providers, async state representation, and a typed event bus. Build your architecture on top; we handle the plumbing.

---

## Features

| Primitive | Purpose |
|---|---|
| `ViewModel` | Abstract base class extending `ChangeNotifier`. Owns state and actions for a single feature surface. |
| `ViewModelScope` | Widget that creates, exposes, and disposes a `ViewModel` for the lifetime of its child subtree. |
| `ViewModelProvider` | `InheritedWidget` that makes a `ViewModel` available to descendants via `of<T>()` or `read<T>()`. |
| `MultiViewModelScope` | Scopes multiple ViewModels without deep nesting. |
| `AsyncValue<T>` | Sealed type (`loading` / `data` / `error`) for representing async state. |
| `Event` / `EventBus<E>` | Typed, broadcast event bus for decoupling cross-ViewModel signals. |

---

## Quick start

```yaml
dependencies:
  view_model_core:
    git:
      url: https://github.com/adaptivstudio/view_model_core.git
```

```dart
// Define
class CounterViewModel extends ViewModel {
  int _count = 0;
  int get count => _count;
  void increment() {
    _count++;
    notifyListeners();
  }
}

// Scope
ViewModelScope<CounterViewModel>(
  create: () => CounterViewModel(),
  child: const CounterPage(),
)

// Consume
final vm = ViewModelProvider.of<CounterViewModel>(context);
```

---

<a href="{{ '/getting-started/' | relative_url }}" class="btn">Get started</a>
<a href="{{ '/api-reference/' | relative_url }}" class="btn">API Reference</a>
