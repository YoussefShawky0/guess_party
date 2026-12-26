import 'package:guess_party/features/chat/domain/entities/chat_message.dart';

class ChatQuestions {
  final _closedIds = <String>{};
  String? _pinnedId;

  ChatMessage? pinned(List<ChatMessage> unanswered, String currentPlayerId) {
    final incoming = unanswered.where(
      (m) => m.askedPlayerId == currentPlayerId,
    );
    final question =
        incoming.where((m) => m.id == _pinnedId).firstOrNull ??
        incoming.where((m) => !_closedIds.contains(m.id)).firstOrNull;
    _pinnedId = question?.id;
    return question;
  }

  void dismiss(String id) {
    _closedIds.add(id);
    if (_pinnedId == id) _pinnedId = null;
  }

  static List<ChatMessage> unanswered(List<ChatMessage> messages) {
    final answered = {for (final message in messages) message.replyToId};
    return messages
        .where((m) => m.askedPlayerId != null && !answered.contains(m.id))
        .toList();
  }
}
