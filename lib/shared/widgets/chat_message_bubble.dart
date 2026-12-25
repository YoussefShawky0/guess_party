import 'package:flutter/material.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/chat/domain/entities/chat_message.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

/// One chat message: the sender's avatar and name (for others) and the text.
class ChatMessageBubble extends StatelessWidget {
  static const double _avatarSize = 28;

  final ChatMessage message;

  /// The sender's room player, when still in the room.
  final Player? sender;
  final bool isCurrentUser;
  final bool isTablet;
  final VoidCallback onLongPress;

  const ChatMessageBubble({
    super.key,
    required this.message,
    required this.sender,
    required this.isCurrentUser,
    required this.isTablet,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final bubble = GestureDetector(
      onLongPress: onLongPress,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.7,
        ),
        decoration: BoxDecoration(
          color: isCurrentUser
              ? AppColors.primary
              : AppColors.of(context).surfaceLight,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isCurrentUser)
              Text(
                message.username,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppColors.of(context).textSecondary,
                  fontSize: isTablet ? 13 : 12,
                ),
              ),
            if (!isCurrentUser) const SizedBox(height: 4),
            Text(
              message.content,
              style: softText(
                context,
                size: isTablet ? 16 : 14,
                color: AppColors.of(context).textPrimary,
              ),
            ),
          ],
        ),
      ),
    );

    return Align(
      alignment: isCurrentUser
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: isCurrentUser
            ? bubble
            : Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PlayerAvatar(
                    key: Key('chat-avatar-${message.id}'),
                    name: message.username,
                    size: _avatarSize,
                    avatarId: sender == null
                        ? null
                        : AvatarCatalog.resolve(
                            sender!.avatarId,
                            seed: sender!.userId,
                          ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(child: bubble),
                ],
              ),
      ),
    );
  }
}
