import 'package:flutter_test/flutter_test.dart';
import 'package:view_model_core/view_model_core.dart';

void main() {
  group('EventBus', () {
    test('emits a typed event to a typed subscriber', () async {
      final bus = EventBus<TestEvent>();
      final received = <TestEvent>[];
      final sub = bus.on<TestEvent>().listen(received.add);

      bus.emit(const _Ping(1));
      bus.emit(const _Pong(2));
      bus.emit(const _Ping(3));

      // Yield so the broadcast stream delivers.
      await Future<void>.delayed(Duration.zero);

      expect(received, hasLength(3));
      expect(received[0], isA<_Ping>());
      expect(received[2], isA<_Ping>());

      await sub.cancel();
      await bus.dispose();
    });

    test('on<T> filters to events of subtype T', () async {
      final bus = EventBus<TestEvent>();
      final pings = <_Ping>[];
      final sub = bus.on<_Ping>().listen(pings.add);

      bus.emit(const _Ping(1));
      bus.emit(const _Pong(2));
      bus.emit(const _Ping(3));

      await Future<void>.delayed(Duration.zero);

      expect(pings, hasLength(2));
      expect(pings.map((p) => p.n).toList(), [1, 3]);

      await sub.cancel();
      await bus.dispose();
    });

    test('multiple subscribers both receive the event', () async {
      final bus = EventBus<TestEvent>();
      var a = 0;
      var b = 0;
      final subA = bus.on<TestEvent>().listen((_) => a++);
      final subB = bus.on<TestEvent>().listen((_) => b++);

      bus.emit(const _Ping(1));
      await Future<void>.delayed(Duration.zero);

      expect(a, 1);
      expect(b, 1);

      await subA.cancel();
      await subB.cancel();
      await bus.dispose();
    });

    test('emitting after dispose throws (closed stream)', () async {
      final bus = EventBus<TestEvent>();
      await bus.dispose();
      expect(() => bus.emit(const _Ping(1)), throwsA(isA<StateError>()));
    });
  });
}

sealed class TestEvent extends Event {
  const TestEvent();
}

class _Ping extends TestEvent {
  const _Ping(this.n);
  final int n;
}

class _Pong extends TestEvent {
  const _Pong(this.n);
  final int n;
}
