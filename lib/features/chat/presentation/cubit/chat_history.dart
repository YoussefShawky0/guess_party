import 'dart:async';

import 'package:guess_party/features/chat/domain/entities/chat_message.dart';
import 'package:guess_party/features/chat/domain/repositories/chat_repository.dart';

class ChatHistoryWatch {
  ChatHistoryWatch(
    ChatRepository repository, {
    required String roomId,
    required String roundId,
    required void Function(ChatMessage) onMessage,
    required void Function() onInterrupted,
  }) {
    _subscription = repository
        .watchNewMessages(
          roomId: roomId,
          roundId: roundId,
          onSubscribed: _markReady,
        )
        .listen(
          onMessage,
          onError: (Object _) {
            onInterrupted();
            _markReady();
          },
          onDone: () {
            onInterrupted();
            _markReady();
          },
        );
  }

  final _ready = Completer<void>();
  late final StreamSubscription<ChatMessage> _subscription;

  Future<void> get ready => _ready.future;

  void _markReady() {
    if (!_ready.isCompleted) _ready.complete();
  }

  Future<void> cancel() {
    _markReady();
    return _subscription.cancel();
  }
}

List<ChatMessage> mergeChatHistory(
  Iterable<ChatMessage> existing,
  Iterable<ChatMessage> incoming,
) {
  final byId = {
    for (final message in existing) message.id: message,
    for (final message in incoming) message.id: message,
  };
  return byId.values.toList(growable: false)..sort((a, b) {
    final byCreatedAt = a.createdAt.compareTo(b.createdAt);
    return byCreatedAt == 0 ? a.id.compareTo(b.id) : byCreatedAt;
  });
}
