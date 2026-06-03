import 'dart:async';

/// Marker base class for events flowing through an [EventBus].
///
/// Concrete events extend [Event] (typically a sealed class) so subscribers
/// can listen to a specific subtype:
/// ```dart
/// sealed class AppEvent extends Event { ... }
/// class AppLogout extends AppEvent { ... }
///
/// bus.on<AppLogout>().listen((_) => reset());
/// ```
abstract class Event {
  const Event();
}

/// A typed, broadcast event bus used to decouple ViewModels that need to
/// react to events owned by other ViewModels (e.g. a "user signed out"
/// signal broadcast by a splash VM that needs to clear ten user-data VMs).
///
/// The bus is generic on the event type [E]. Most apps will use a sealed
/// [Event] hierarchy and listen to a specific subtype via [on].
class EventBus<E extends Event> {
  final StreamController<E> _controller = StreamController<E>.broadcast();

  /// Stream of events of type [E] (and all subclasses).
  ///
  /// Listeners receive every event emitted via [emit] whose runtime type
  /// matches [T] (or a subclass of it).
  Stream<T> on<T extends E>() {
    return _controller.stream.where((event) => event is T).cast<T>();
  }

  /// Broadcast [event] to every active subscriber.
  void emit(E event) {
    _controller.add(event);
  }

  /// Stop accepting new events and close all subscriber streams.
  ///
  /// Safe to call multiple times.
  Future<void> dispose() async {
    if (!_controller.isClosed) {
      await _controller.close();
    }
  }
}
