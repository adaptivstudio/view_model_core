import 'package:flutter/widgets.dart';
import 'package:view_model_core/view_model_core.dart';

/// InheritedWidget that exposes a [ViewModel] of type [T] to descendants.
///
/// Use [of] to look the VM up by type:
/// ```dart
/// final vm = ViewModelProvider.of<MyViewModel>(context);
/// ```
///
/// In most cases, prefer [ViewModelScope] which creates and disposes the VM
/// automatically. Use [ViewModelProvider] directly only when the VM is
/// constructed outside of the widget tree (e.g. an app-wide VM held by a
/// service container).
class ViewModelProvider<T extends ViewModel> extends InheritedWidget {
  const ViewModelProvider({required this.viewModel, required super.child, super.key});

  final T viewModel;

  /// Look up the [T] ViewModel exposed by the nearest [ViewModelProvider].
  ///
  /// Throws if no provider of the requested type is found in the widget
  /// tree above [context].
  static T of<T extends ViewModel>(BuildContext context) {
    final provider = context.dependOnInheritedWidgetOfExactType<ViewModelProvider<T>>();
    assert(
      provider != null,
      'No ViewModelProvider<$T> found in context. '
      'Wrap your widget in a ViewModelScope<$T> or insert a ViewModelProvider<$T> above it.',
    );
    return provider!.viewModel;
  }

  /// Read the [T] ViewModel without establishing an inheritance dependency.
  ///
  /// Useful inside callbacks (e.g. button `onPressed`) where you do not
  /// want the calling widget to rebuild when the VM notifies.
  static T read<T extends ViewModel>(BuildContext context) {
    final provider = context.getInheritedWidgetOfExactType<ViewModelProvider<T>>();
    assert(
      provider != null,
      'No ViewModelProvider<$T> found in context. '
      'Wrap your widget in a ViewModelScope<$T> or insert a ViewModelProvider<$T> above it.',
    );
    return provider!.viewModel;
  }

  @override
  bool updateShouldNotify(ViewModelProvider<T> oldWidget) {
    return oldWidget.viewModel != viewModel;
  }
}
