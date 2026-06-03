import 'package:flutter/foundation.dart';

/// Base class for all ViewModels.
///
/// A [ViewModel] owns the state and actions for a single feature surface.
/// It is a [ChangeNotifier] so widgets can subscribe via [ListenableBuilder]
/// or [AnimatedBuilder] and rebuild when [notifyListeners] fires.
///
/// A ViewModel is created by a [ViewModelScope] (or, for app-wide VMs,
/// constructed once at startup and held by a service container) and is
/// disposed when the owning scope leaves the tree.
///
/// Subclasses that own subscriptions or other resources should override
/// [dispose] to release them, then call `super.dispose()`:
/// ```dart
/// @override
/// void dispose() {
///   _subscription.cancel();
///   super.dispose();
/// }
/// ```
abstract class ViewModel extends ChangeNotifier {
  ViewModel();
}
