---
layout: default
title: Example
---

# Realtime Chat Example

A complete walkthrough of a single screen that combines every primitive in `view_model_core`: a chat page that **loads recent messages, subscribes to a realtime stream of incoming messages, sends new messages with an optimistic update, and surfaces connection drops through an app-wide banner**.

The realtime source is kept abstract: the repository exposes a `Stream<Message>`. Swap the implementation for WebSockets, Firestore, Supabase, SSE, or anything else without touching the ViewModel.

---

## Architecture at a glance

```
ChatRepository (Stream<Message> + sendMessage)
        │
        ▼
ChatViewModel ───── SendMessageCommand
   │   │   │
   │   │   └────────► AsyncValue<List<Message>>  (rendered by ChatPage)
   │   │
   │   └──── EventBus<AppEvent> ──► ConnectionViewModel ──► ConnectionBanner
   │
   └──── owns Stream subscription, disposes on unmount
```

Two ViewModels:
- **`ConnectionViewModel`** lives at the app level and listens to disconnect/reconnect events.
- **`ChatViewModel`** lives for the chat screen and owns the message list, the stream subscription, and the send command.

---

## 1. The domain layer

A plain data class and a repository interface. No `view_model_core` dependency here.

```dart
class Message {
  const Message({
    required this.id,
    required this.author,
    required this.text,
    required this.sentAt,
    this.pending = false,
  });

  final String id;
  final String author;
  final String text;
  final DateTime sentAt;
  final bool pending;

  Message copyWith({bool? pending}) => Message(
    id: id,
    author: author,
    text: text,
    sentAt: sentAt,
    pending: pending ?? this.pending,
  );
}

abstract class ChatRepository {
  Future<List<Message>> loadRecent();
  Stream<Message> incomingMessages();
  Future<Message> sendMessage(String text);
}
```

The `incomingMessages()` stream is the realtime hook. A concrete implementation might wrap a `WebSocketChannel`, a Firestore `snapshots()` call, or a Supabase channel — the ViewModel doesn't care.

---

## 2. App-wide events

A sealed `AppEvent` hierarchy that any ViewModel can publish to or subscribe to via the shared `EventBus`.

```dart
import 'package:view_model_core/view_model_core.dart';

sealed class AppEvent extends Event {
  const AppEvent();
}

class ChatDisconnected extends AppEvent {
  const ChatDisconnected(this.error);
  final Object error;
}

class ChatReconnected extends AppEvent {
  const ChatReconnected();
}
```

Using a sealed class keeps the event surface enumerable and makes filtering type-safe.

---

## 3. The send command

A custom sealed state type, not `AsyncValue`. `SendMessageCommand` doesn't return a value the UI cares about — it only needs to convey idle / in-flight / failed — so a bespoke type is clearer than `AsyncValue<void>`.

```dart
sealed class SendState {
  const SendState();
}

class SendIdle extends SendState {
  const SendIdle();
}

class SendInFlight extends SendState {
  const SendInFlight();
}

class SendFailed extends SendState {
  const SendFailed(this.error);
  final Object error;
}

class SendMessageCommand extends Command<SendState> {
  SendMessageCommand(this._repo) : super(const SendIdle());

  final ChatRepository _repo;

  Future<void> send(String text) => execute(() async {
    value = const SendInFlight();
    try {
      await _repo.sendMessage(text);
      value = const SendIdle();
    } catch (e) {
      value = SendFailed(e);
    }
  });
}
```

`execute` guards against rapid double-taps: a second call while `running` is `true` is silently dropped. The command also dedicates a single object to "the state of sending", so the input field can bind to it without cluttering the ViewModel with `_sending` / `_sendError` flags.

---

## 4. The chat ViewModel

The heart of the example. It:

1. Loads the initial message list (one-shot fetch) into an `AsyncValue<List<Message>>`.
2. Subscribes to the realtime stream as soon as it's constructed.
3. Appends incoming messages to the in-memory list.
4. Inserts an optimistic "pending" message when the user sends, then either clears the flag or removes the message based on the command result.
5. Forwards stream errors as `ChatDisconnected` events on the bus.
6. Cancels the subscription and disposes the command in `dispose()`.

```dart
import 'dart:async';
import 'package:view_model_core/view_model_core.dart';

class ChatViewModel extends ViewModel {
  ChatViewModel(this._repo, this._bus) {
    sendCommand = SendMessageCommand(_repo);
    _load();
    _subscribe();
  }

  final ChatRepository _repo;
  final EventBus<AppEvent> _bus;

  late final SendMessageCommand sendCommand;
  StreamSubscription<Message>? _subscription;

  AsyncValue<List<Message>> _messages = const AsyncValue.loading();
  AsyncValue<List<Message>> get messages => _messages;

  Future<void> _load() async {
    try {
      final recent = await _repo.loadRecent();
      _messages = AsyncValue.data(recent);
    } catch (e, st) {
      _messages = AsyncValue.error(e, st);
    }
    notifyListeners();
  }

  void _subscribe() {
    _subscription = _repo.incomingMessages().listen(
      _onIncoming,
      onError: (Object e, StackTrace _) => _bus.emit(ChatDisconnected(e)),
      onDone: () => _bus.emit(const ChatReconnected()),
    );
  }

  void _onIncoming(Message msg) {
    final current = _messages;
    if (current is AsyncData<List<Message>>) {
      _messages = AsyncValue.data([...current.value, msg]);
      notifyListeners();
    }
  }

  Future<void> send(String text) async {
    final pending = Message(
      id: 'local-${DateTime.now().microsecondsSinceEpoch}',
      author: 'me',
      text: text,
      sentAt: DateTime.now(),
      pending: true,
    );
    _appendLocal(pending);

    await sendCommand.send(text);

    if (sendCommand.value is SendFailed) {
      _removeLocal(pending.id);
    } else {
      _markSent(pending.id);
    }
  }

  void _appendLocal(Message msg) {
    final current = _messages;
    if (current is AsyncData<List<Message>>) {
      _messages = AsyncValue.data([...current.value, msg]);
      notifyListeners();
    }
  }

  void _removeLocal(String id) {
    final current = _messages;
    if (current is AsyncData<List<Message>>) {
      _messages = AsyncValue.data(
        current.value.where((m) => m.id != id).toList(),
      );
      notifyListeners();
    }
  }

  void _markSent(String id) {
    final current = _messages;
    if (current is AsyncData<List<Message>>) {
      _messages = AsyncValue.data([
        for (final m in current.value)
          if (m.id == id) m.copyWith(pending: false) else m,
      ]);
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    sendCommand.dispose();
    super.dispose();
  }
}
```

A few patterns worth pointing out:

- The constructor kicks off both the load and the subscription. Because the VM is created lazily by `ViewModelScope`, this runs exactly when the screen appears.
- `AsyncValue` is pattern-matched with `is AsyncData<...>` so we can both read the list and replace it in one step. `whenOrNull` would also work but is awkward when you need to *mutate* the data branch.
- Optimistic updates live in the ViewModel, not the command. The command stays focused on "did the network call succeed?".
- `dispose` cancels the stream subscription before calling `super.dispose()`. Forgetting this is the #1 source of leaks in ViewModel-based apps.

---

## 5. The connection ViewModel

App-wide. Listens to the same `EventBus` and exposes a single boolean for any banner widget to render.

```dart
import 'dart:async';
import 'package:view_model_core/view_model_core.dart';

class ConnectionViewModel extends ViewModel {
  ConnectionViewModel(this._bus) {
    _disconnects = _bus.on<ChatDisconnected>().listen(_onDisconnect);
    _reconnects = _bus.on<ChatReconnected>().listen(_onReconnect);
  }

  final EventBus<AppEvent> _bus;
  late final StreamSubscription<ChatDisconnected> _disconnects;
  late final StreamSubscription<ChatReconnected> _reconnects;

  bool _connected = true;
  bool get connected => _connected;

  Object? _lastError;
  Object? get lastError => _lastError;

  void _onDisconnect(ChatDisconnected e) {
    _connected = false;
    _lastError = e.error;
    notifyListeners();
  }

  void _onReconnect(ChatReconnected _) {
    _connected = true;
    _lastError = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disconnects.cancel();
    _reconnects.cancel();
    super.dispose();
  }
}
```

`ConnectionViewModel` never references `ChatViewModel` directly. They communicate purely through events, so adding a second realtime feature later (e.g. presence) just means emitting more event types — no changes here.

---

## 6. Wiring

Construct the bus and repository once at app startup, then scope the two ViewModels at the correct levels.

```dart
import 'package:flutter/material.dart';
import 'package:view_model_core/view_model_core.dart';

void main() {
  final bus = EventBus<AppEvent>();
  final chatRepo = WebSocketChatRepository();
  runApp(ChatApp(bus: bus, chatRepo: chatRepo));
}

class ChatApp extends StatelessWidget {
  const ChatApp({super.key, required this.bus, required this.chatRepo});

  final EventBus<AppEvent> bus;
  final ChatRepository chatRepo;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: ViewModelScope<ConnectionViewModel>(
        create: () => ConnectionViewModel(bus),
        child: Scaffold(
          appBar: AppBar(title: const Text('Chat')),
          body: Column(
            children: [
              const ConnectionBanner(),
              Expanded(
                child: ViewModelScope<ChatViewModel>(
                  create: () => ChatViewModel(chatRepo, bus),
                  child: const ChatPage(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
```

Why the two nested scopes?

- `ConnectionViewModel` lives as long as the app is open. Mounting it once at the top means the banner survives navigation between screens.
- `ChatViewModel` lives only while the chat screen is mounted. Its stream subscription, optimistic state, and command are all torn down on pop.

If the app grew to several app-wide VMs (auth, theme, feature flags), swap the outer `ViewModelScope` for a `MultiViewModelScope`:

```dart
MultiViewModelScope(
  scopes: [
    ScopeValue<EventBus<AppEvent>>.value, // hypothetical bus VM wrapper
    ScopeCreate<ConnectionViewModel>(() => ConnectionViewModel(bus)),
    ScopeCreate<CurrentUserViewModel>(() => CurrentUserViewModel(authService)),
  ],
  child: const ChatApp(),
)
```

---

## 7. The widgets

### Connection banner

Rebuilds via `ListenableBuilder`. When the VM reports `connected == true` it collapses to a zero-size box.

```dart
class ConnectionBanner extends StatelessWidget {
  const ConnectionBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = ViewModelProvider.of<ConnectionViewModel>(context);
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        if (vm.connected) return const SizedBox.shrink();
        return Container(
          width: double.infinity,
          color: Colors.amber.shade100,
          padding: const EdgeInsets.all(8),
          child: Text(
            'Disconnected — reconnecting… (${vm.lastError})',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        );
      },
    );
  }
}
```

### Chat page

Renders the three `AsyncValue` states explicitly. The pending flag on each message becomes a faded-out style.

```dart
class ChatPage extends StatelessWidget {
  const ChatPage({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = ViewModelProvider.of<ChatViewModel>(context);
    return Column(
      children: [
        Expanded(
          child: ListenableBuilder(
            listenable: vm,
            builder: (context, _) => vm.messages.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Failed to load: $e')),
              data: (messages) => ListView.builder(
                itemCount: messages.length,
                itemBuilder: (context, i) {
                  final msg = messages[i];
                  return Opacity(
                    opacity: msg.pending ? 0.5 : 1,
                    child: ListTile(
                      title: Text(msg.author),
                      subtitle: Text(msg.text),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        const MessageInput(),
      ],
    );
  }
}
```

### Message input

Binds to `vm.sendCommand` via `ValueListenableBuilder`. While the command is in flight the icon swaps for a spinner and the field is disabled. If the send fails the error message surfaces below the field.

```dart
class MessageInput extends StatefulWidget {
  const MessageInput({super.key});

  @override
  State<MessageInput> createState() => _MessageInputState();
}

class _MessageInputState extends State<MessageInput> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = ViewModelProvider.read<ChatViewModel>(context);
    return ValueListenableBuilder<SendState>(
      valueListenable: vm.sendCommand,
      builder: (context, state, _) {
        final sending = state is SendInFlight;
        return Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  enabled: !sending,
                  decoration: InputDecoration(
                    hintText: 'Type a message…',
                    errorText: state is SendFailed ? '${state.error}' : null,
                  ),
                ),
              ),
              IconButton(
                icon: sending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send),
                onPressed: sending
                    ? null
                    : () {
                        final text = _controller.text.trim();
                        if (text.isEmpty) return;
                        _controller.clear();
                        vm.send(text);
                      },
              ),
            ],
          ),
        );
      },
    );
  }
}
```

Note the `ViewModelProvider.read` (not `of`): the input field doesn't need to rebuild when the VM notifies — it rebuilds when *the command* notifies. Using `read` avoids unnecessary rebuilds of the entire input row whenever a new message arrives.

---

## Key takeaways

| Concern | Where it lives |
|---|---|
| Realtime stream subscription | `ChatViewModel` constructor + `dispose` |
| Initial-load uncertainty | `AsyncValue<List<Message>>` on the ViewModel |
| Optimistic updates | ViewModel mutates its own list; command stays focused on the network call |
| Sending state (idle / in-flight / failed) | `SendMessageCommand` with a custom sealed state type |
| Cross-VM signalling (disconnect / reconnect) | `EventBus<AppEvent>` |
| App-wide reactive UI (banner) | `ConnectionViewModel` scoped at the top of the tree |
| Per-screen lifecycle | `ViewModelScope<ChatViewModel>` around the page |

The `ChatViewModel` doesn't know there's a banner. The `ConnectionViewModel` doesn't know there's a chat. Both stay testable in isolation because the only thing that crosses the boundary is a typed event.
