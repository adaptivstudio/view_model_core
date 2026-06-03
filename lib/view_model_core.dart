/// Bare-bone ViewModel primitives for Acramed mobile apps.
///
/// Exports the framework pieces needed to build and wire [ViewModel]s:
///
/// - [ViewModel] — abstract base class extending [ChangeNotifier].
/// - [ViewModelProvider] — [InheritedWidget] that exposes a VM to descendants.
/// - [ViewModelScope] — widget that owns a VM for the lifetime of its
///   [child] subtree (creates it on mount, disposes it on unmount).
/// - [Command] — reusable unit of async work with a running guard.
/// - [AsyncValue] — sealed type for async state (loading/data/error).
/// - [Event] / [EventBus] — typed, broadcast event bus for cross-VM signals.
library;

export 'src/async_value.dart';
export 'src/command.dart';
export 'src/event_bus.dart';
export 'src/multi_view_model_scope.dart';
export 'src/view_model.dart';
export 'src/view_model_provider.dart';
export 'src/view_model_scope.dart';
