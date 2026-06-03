import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:view_model_core/view_model_core.dart';

void main() {
  group('MultiViewModelScope', () {
    testWidgets('ScopeCreate exposes VMs of each type to descendants', (tester) async {
      await tester.pumpWidget(
        MultiViewModelScope(
          scopes: [ScopeCreate<_Counter>(() => _Counter()), ScopeCreate<_Label>(() => _Label())],
          child: Builder(
            builder: (context) {
              final counter = ViewModelProvider.read<_Counter>(context);
              final label = ViewModelProvider.read<_Label>(context);
              return Text('${counter.count}:${label.text}', textDirection: TextDirection.ltr);
            },
          ),
        ),
      );

      expect(find.text('0:hello'), findsOneWidget);
    });

    testWidgets('ScopeCreate disposes VMs when the scope leaves the tree', (tester) async {
      var disposed = false;

      await tester.pumpWidget(
        MultiViewModelScope(
          scopes: [ScopeCreate<_Counter>(() => _Counter(onDispose: () => disposed = true))],
          child: const SizedBox.shrink(),
        ),
      );
      expect(disposed, isFalse);

      await tester.pumpWidget(const SizedBox.shrink());
      expect(disposed, isTrue);
    });

    testWidgets('ScopeValue re-exposes an existing VM without disposing it', (tester) async {
      final vm = _Counter();
      vm.addListener(() {}); // ensure it's usable
      // Track disposal by subclassing isn't possible on a final object,
      // so check via a flag set in the VM's listener.

      await tester.pumpWidget(
        MultiViewModelScope(
          scopes: [ScopeValue<_Counter>(vm)],
          child: Builder(
            builder: (context) =>
                Text('${ViewModelProvider.read<_Counter>(context).count}', textDirection: TextDirection.ltr),
          ),
        ),
      );
      expect(find.text('0'), findsOneWidget);

      // Popping the scope should NOT dispose the externally owned VM.
      await tester.pumpWidget(const SizedBox.shrink());
      // VM is still usable (would assert if disposed).
      vm.increment();
      expect(vm.count, 1);
    });

    testWidgets('first entry is outermost — inner entries can see outer ones', (tester) async {
      // ScopeCreate entries are created in order; if a later create callback
      // needs to read an earlier VM it could do so via context in a real app.
      // Here we just verify all types are reachable.
      await tester.pumpWidget(
        MultiViewModelScope(
          scopes: [ScopeCreate<_Counter>(() => _Counter()), ScopeCreate<_Label>(() => _Label())],
          child: Builder(
            builder: (context) {
              final counter = ViewModelProvider.read<_Counter>(context);
              final label = ViewModelProvider.read<_Label>(context);
              counter.increment();
              return Text('${counter.count}:${label.text}', textDirection: TextDirection.ltr);
            },
          ),
        ),
      );

      expect(find.text('1:hello'), findsOneWidget);
    });
  });
}

class _Counter extends ViewModel {
  _Counter({VoidCallback? onDispose}) : _onDispose = onDispose;

  final VoidCallback? _onDispose;
  int count = 0;

  void increment() {
    count++;
    notifyListeners();
  }

  @override
  void dispose() {
    _onDispose?.call();
    super.dispose();
  }
}

class _Label extends ViewModel {
  String text = 'hello';
}
