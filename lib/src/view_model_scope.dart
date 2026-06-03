import 'package:flutter/widgets.dart';
import 'package:view_model_core/view_model_core.dart';

/// Owns a single [ViewModel] of type [T] for the lifetime of [child].
///
/// The VM is created once in [State.initState] (or supplied via [viewModel])
/// and exposed to descendants via a [ViewModelProvider]. It is disposed in
/// [State.dispose], in the same order as a [ChangeNotifier] in a
/// [ListenableBuilder] would be.
///
/// [create] is required unless [viewModel] is provided (useful for tests
/// that pre-build a VM and inject it).
class ViewModelScope<T extends ViewModel> extends StatefulWidget {
  const ViewModelScope({required this.create, required this.child, super.key}) : viewModel = null;

  const ViewModelScope.value({required T this.viewModel, required this.child, super.key}) : create = null;

  final T Function()? create;
  final T? viewModel;
  final Widget child;

  @override
  State<ViewModelScope<T>> createState() => _ViewModelScopeState<T>();
}

class _ViewModelScopeState<T extends ViewModel> extends State<ViewModelScope<T>> {
  late final T _viewModel;

  @override
  void initState() {
    super.initState();
    if (widget.viewModel != null) {
      _viewModel = widget.viewModel as T;
    } else {
      _viewModel = widget.create!();
    }
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ViewModelProvider<T>(viewModel: _viewModel, child: widget.child);
  }
}
