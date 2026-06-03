import 'package:flutter/widgets.dart';
import 'package:view_model_core/view_model_core.dart';

/// An entry in a [MultiViewModelScope]. Each entry contributes one [ViewModel]
/// to the widget tree. Two variants exist:
///
/// - [ScopeCreate] — creates and **owns** a new VM (disposed on unmount).
/// - [ScopeValue] — re-exposes an existing VM without taking ownership.
sealed class ViewModelEntry {
  const ViewModelEntry();

  Widget _wrap(Widget child);
}

/// Creates a [ViewModel] of type [T] via [create] and exposes it to
/// descendants. The VM is disposed when the surrounding [MultiViewModelScope]
/// leaves the tree.
final class ScopeCreate<T extends ViewModel> extends ViewModelEntry {
  const ScopeCreate(this.create);

  final T Function() create;

  @override
  Widget _wrap(Widget child) => ViewModelScope<T>(create: create, child: child);
}

/// Re-exposes an existing [ViewModel] of type [T] (e.g. one held by the
/// service locator) without taking ownership — the VM is **not** disposed
/// when the [MultiViewModelScope] leaves the tree.
final class ScopeValue<T extends ViewModel> extends ViewModelEntry {
  const ScopeValue(this.viewModel);

  final T viewModel;

  @override
  Widget _wrap(Widget child) => ViewModelProvider<T>(viewModel: viewModel, child: child);
}

/// Scopes multiple [ViewModel]s without deep nesting.
///
/// Each entry in [scopes] is one VM. Entries are applied outermost-first
/// (index 0 is the outermost scope), so VMs declared earlier can be read by
/// VMs declared later via `ViewModelProvider.read<T>(context)` inside their
/// `create` callbacks.
///
/// ```dart
/// MultiViewModelScope(
///   scopes: [
///     ScopeValue<CurrentUserViewModel>(locator<CurrentUserViewModel>()),
///     ScopeCreate<RealtimeViewModel>(() => RealtimeViewModel()),
///     ScopeCreate<RequestsViewModel>(() => RequestsViewModel()),
///   ],
///   child: this,
/// )
/// ```
class MultiViewModelScope extends StatelessWidget {
  const MultiViewModelScope({required this.scopes, required this.child, super.key});

  final List<ViewModelEntry> scopes;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return scopes.reversed.fold<Widget>(child, (inner, entry) => entry._wrap(inner));
  }
}
