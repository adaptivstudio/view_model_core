import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:view_model_core/view_model_core.dart';

void main() {
  group('ViewModelScope + ViewModelProvider', () {
    testWidgets('creates the VM once and exposes it to descendants', (tester) async {
      var lookupCount = 0;
      final vm = await _pumpAndGetVM<_CounterViewModel>(
        tester,
        create: _CounterViewModel.new,
        onRead: (ctx) {
          lookupCount++;
          return ViewModelProvider.of<_CounterViewModel>(ctx);
        },
      );

      expect(lookupCount, 1);
      expect(vm.count, 0);

      vm.increment();
      expect(vm.count, 1);
    });

    testWidgets('disposes the VM when the scope leaves the tree', (tester) async {
      var disposed = false;
      await tester.pumpWidget(
        ViewModelScope<_DisposableViewModel>(
          create: () => _DisposableViewModel(onDispose: () => disposed = true),
          child: const _Probe(),
        ),
      );

      expect(disposed, isFalse);
      await tester.pumpWidget(const SizedBox.shrink());
      expect(disposed, isTrue);
    });

    testWidgets('ViewModelScope.value reuses the provided VM and disposes it', (tester) async {
      final vm = _CounterViewModel();
      var disposed = false;
      vm.addDisposeListener(() => disposed = true);

      await tester.pumpWidget(ViewModelScope<_CounterViewModel>.value(viewModel: vm, child: const _Probe()));
      expect(disposed, isFalse);

      await tester.pumpWidget(const SizedBox.shrink());
      expect(disposed, isTrue);
    });

    testWidgets('of<T> throws when no provider of type T is in scope', (tester) async {
      late Object caught;
      await tester.pumpWidget(
        Builder(
          builder: (context) {
            try {
              ViewModelProvider.of<_CounterViewModel>(context);
            } catch (e) {
              caught = e;
            }
            return const SizedBox.shrink();
          },
        ),
      );
      expect(caught, isA<AssertionError>());
    });
  });
}

Future<T> _pumpAndGetVM<T extends ViewModel>(
  WidgetTester tester, {
  required T Function() create,
  required T Function(BuildContext) onRead,
}) async {
  T? captured;
  await tester.pumpWidget(
    ViewModelScope<T>(
      create: create,
      child: Builder(
        builder: (context) {
          captured = onRead(context);
          return const SizedBox.shrink();
        },
      ),
    ),
  );
  return captured!;
}

class _Probe extends StatelessWidget {
  const _Probe();
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _CounterViewModel extends ViewModel {
  int count = 0;
  final List<VoidCallback> _onDispose = [];
  void increment() {
    count++;
    notifyListeners();
  }

  void addDisposeListener(VoidCallback cb) => _onDispose.add(cb);

  @override
  void dispose() {
    for (final cb in _onDispose) {
      cb();
    }
    super.dispose();
  }
}

class _DisposableViewModel extends ViewModel {
  _DisposableViewModel({required this.onDispose});
  final VoidCallback onDispose;

  @override
  void dispose() {
    onDispose();
    super.dispose();
  }
}
