import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:view_model_core/view_model_core.dart';

void main() {
  group('ViewModel', () {
    test('is a ChangeNotifier and notifies listeners', () {
      final vm = _CounterViewModel();
      var notifications = 0;
      vm.addListener(() => notifications++);

      vm.increment();
      vm.increment();

      expect(notifications, 2);
      expect(vm.count, 2);
    });

    test('dispose is final — listening after dispose throws', () {
      final vm = _CounterViewModel();
      vm.dispose();
      expect(() => vm.increment(), throwsA(isA<AssertionError>()));
    });

    test('subclasses can override dispose to release resources', () {
      var released = false;
      final vm = _ResourceOwningViewModel(onDispose: () => released = true);

      vm.dispose();

      expect(released, isTrue);
    });
  });
}

class _CounterViewModel extends ViewModel {
  int count = 0;
  void increment() {
    count++;
    notifyListeners();
  }
}

class _ResourceOwningViewModel extends ViewModel {
  _ResourceOwningViewModel({required this.onDispose});
  final VoidCallback onDispose;

  @override
  void dispose() {
    onDispose();
    super.dispose();
  }
}
