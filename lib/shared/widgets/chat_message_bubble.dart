import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/chat/domain/entities/chat_message.dart';
import 'package:guess_party/features/report/presentation/widgets/player_options_button.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:guess_party/shared/design/soft_text.dart';

const double _avatarSize = 34;

class ChatMessageBubble extends StatelessWidget {
  const ChatMessageBubble({
    super.key,
    required this.message,
    required this.sender,
    required this.isCurrentUser,
    required this.onLongPress,
    this.questionLabel,
    this.quote,
    this.senderFrame = FrameId.plain,
    this.onOptions,
  });

  final ChatMessage message;
  final Player? sender;
  final bool isCurrentUser;
  final VoidCallback onLongPress;
  final String? questionLabel;
  final String? quote;
  final FrameId senderFrame;

  /// The ⋮ beside someone else's message; null shows none.
  final VoidCallback? onOptions;

  @override
  Widget build(BuildContext context) {
    // Someone else's bubble is a card on the light page, so it needs dark text.
    final onCard =
        !isCurrentUser && Theme.of(context).brightness == Brightness.light;
    final colors = AppColors.of(context);
    final bubble = GestureDetector(
      onLongPress: onLongPress,
      behavior: HitTestBehavior.translucent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
        child: Align(
          alignment: AlignmentDirectional.bottomStart,
          heightFactor: 1,
          widthFactor: 1,
          child: Container(
            key: ValueKey('chat-bubble-${message.id}'),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            constraints: const BoxConstraints(maxWidth: 245),
            decoration: BoxDecoration(
              color: isCurrentUser
                  ? AppColors.primary
                  : onCard
                  ? colors.cardBg
                  : AppColors.surface,
              borderRadius: BorderRadiusDirectional.only(
                topStart: const Radius.circular(18),
                topEnd: const Radius.circular(18),
                bottomStart: Radius.circular(isCurrentUser ? 18 : 5),
                bottomEnd: Radius.circular(isCurrentUser ? 5 : 18),
              ),
              border: questionLabel == null
                  ? null
                  : Border.all(color: AppColors.rewardGold, width: 2.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (questionLabel case final label?)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      label,
                      style: softText(
                        context,
                        size: 14,
                        weight: 700,
                        color: onCard
                            ? AppColors.warningOnLight
                            : AppColors.rewardGold,
                      ),
                    ),
                  )
                else if (!isCurrentUser)
                  Text(
                    message.username,
                    style: softText(
                      context,
                      size: 13,
                      weight: 700,
                      color: onCard
                          ? colors.textSecondary
                          : AppColors.textMuted,
                    ),
                  ),
                if (quote case final text?)
                  Container(
                    key: ValueKey('chat-quote-${message.id}'),
                    decoration: const BoxDecoration(
                      border: BorderDirectional(
                        start: BorderSide(
                          color: AppColors.rewardGold,
                          width: 3,
                        ),
                      ),
                    ),
                    padding: const EdgeInsetsDirectional.only(start: 8),
                    child: Text(
                      text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: softText(
                        context,
                        size: 14,
                        weight: 500,
                        color: onCard
                            ? colors.textSecondary
                            : AppColors.talkQuote,
                      ),
                    ),
                  ),
                Text(
                  message.content,
                  style: softText(
                    context,
                    size: 16,
                    weight: 500,
                    color: onCard ? colors.textPrimary : AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return Align(
      alignment: isCurrentUser
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: isCurrentUser
          ? bubble
          : Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Padding(
                  padding: EdgeInsets.all(
                    PlayerAvatar.roomFor(_avatarSize, senderFrame),
                  ),
                  child: PlayerAvatar(
                    key: Key('chat-avatar-${message.id}'),
                    name: message.username,
                    size: _avatarSize,
                    avatarId: sender == null
                        ? null
                        : AvatarCatalog.resolve(
                            sender!.avatarId,
                            seed: sender!.userId,
                          ),
                    frameId: senderFrame,
                  ),
                ),
                const SizedBox(width: 9),
                Flexible(child: bubble),
                if (onOptions case final options?)
                  PlayerOptionsButton(
                    key: Key('chat-options-${message.id}'),
                    name: message.username,
                    onPressed: options,
                  ),
              ],
            ),
    );
  }
}
