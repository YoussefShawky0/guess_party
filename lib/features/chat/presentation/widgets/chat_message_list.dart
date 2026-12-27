import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/chat/domain/entities/chat_message.dart';
import 'package:guess_party/features/chat/presentation/cubit/chat_state.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:guess_party/shared/widgets/chat_message_bubble.dart';

class ChatMessageList extends StatelessWidget {
  const ChatMessageList({
    super.key,
    required this.state,
    required this.controller,
    required this.players,
    required this.currentPlayerId,
    required this.loadOlder,
    required this.onMessageActions,
    required this.compact,
  });

  final ChatState state;
  final ScrollController controller;
  final Map<String, Player> players;
  final String currentPlayerId;
  final VoidCallback loadOlder;
  final ValueChanged<ChatMessage> onMessageActions;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final current = state;
    if (current is ChatFailure) {
      return _notice(
        context,
        localizedErrorMessage(context.l10n, current.code),
      );
    }
    if (current is! ChatLoaded) {
      return Center(
        child: CircularProgressIndicator(
          value: MediaQuery.disableAnimationsOf(context) ? 0.5 : null,
          color: AppColors.primary,
        ),
      );
    }
    if (current.messages.isEmpty) {
      return _notice(context, context.l10n.noMessages);
    }

    final l10n = context.l10n;
    final messagesById = {
      for (final message in current.messages) message.id: message,
    };
    final playerNames = {
      for (final message in current.messages)
        message.playerId: message.username,
      for (final player in players.values) player.id: player.username,
    };
    return ListView.separated(
      key: const Key('chat-messages'),
      reverse: true,
      controller: controller,
      padding: EdgeInsets.fromLTRB(
        compact ? 8 : 18,
        8,
        compact ? 8 : 18,
        compact ? 4 : 10,
      ),
      itemCount: current.messages.length + (current.nextCursor != null ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        if (index == current.messages.length) {
          return Center(
            child: TextButton(
              onPressed: current.isLoadingOlder ? null : loadOlder,
              child: Text(
                current.isLoadingOlder
                    ? l10n.loadingMessages
                    : l10n.loadOlderMessages,
              ),
            ),
          );
        }
        final message = current.messages[current.messages.length - 1 - index];
        final mine = message.playerId == currentPlayerId;
        final recipient = message.askedPlayerId;
        final recipientName = playerNames[recipient] ?? l10n.chatFormerPlayer;
        final question = messagesById[message.replyToId];
        return ChatMessageBubble(
          message: message,
          sender: players[message.playerId],
          senderFrame: players[message.playerId]?.frameId ?? FrameId.plain,
          isCurrentUser: mine,
          questionLabel: switch (recipient) {
            null => null,
            _ when mine => l10n.chatYouAsked(recipientName),
            _ when recipient == currentPlayerId => l10n.chatAsksYou(
              message.username,
            ),
            _ => l10n.chatAsksPlayer(message.username, recipientName),
          },
          quote: question != null && !current.hides(question.playerId)
              ? question.content
              : null,
          onLongPress: () => onMessageActions(message),
          onOptions: mine ? null : () => onMessageActions(message),
        );
      },
    );
  }

  Widget _notice(BuildContext context, String text) => Center(
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: softText(
        context,
        size: 14,
        color: AppColors.of(context).textSecondary,
      ),
    ),
  );
}
