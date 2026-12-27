import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/chat/presentation/widgets/chat_player_row.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/soft_text.dart';

class ChatPrompt extends StatelessWidget {
  const ChatPrompt({
    super.key,
    required this.player,
    required this.name,
    required this.title,
    this.question,
    required this.onClose,
    required this.compact,
  });

  final Player? player;
  final String name;
  final String title;
  final String? question;
  final VoidCallback? onClose;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    // The prompt sits on the composer, which is a pale card in light.
    final dark = Theme.of(context).brightness == Brightness.dark;
    final soft = dark
        ? AppColors.talkQuote
        : AppColors.of(context).textSecondary;
    return Padding(
      padding: EdgeInsets.only(bottom: compact ? 2 : 10),
      child: Row(
        children: [
          ChatRingedFace(
            name: name,
            player: player,
            size: 38,
            ring: AppColors.rewardGold,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: compact ? 110 : 128),
              child: SingleChildScrollView(
                primary: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: softText(
                        context,
                        size: compact ? 14 : 17,
                        weight: 800,
                        color: dark
                            ? AppColors.rewardGold
                            : AppColors.warningOnLight,
                      ).copyWith(height: 1.2),
                    ),
                    if (question case final text?)
                      Tooltip(
                        message: text,
                        child: Text(
                          text,
                          maxLines: compact ? 1 : 2,
                          overflow: TextOverflow.ellipsis,
                          style: softText(
                            context,
                            size: compact ? 12 : 13,
                            color: soft,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            key: const Key('chat-close-prompt'),
            onPressed: onClose,
            tooltip: context.l10n.chatDismissPrompt,
            icon: Icon(Icons.close, color: soft),
            constraints: const BoxConstraints.tightFor(width: 48, height: 48),
          ),
        ],
      ),
    );
  }
}
