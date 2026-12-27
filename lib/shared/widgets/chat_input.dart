import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/chat/presentation/widgets/chat_send_button.dart';
import 'package:guess_party/shared/design/soft_text.dart';

class ChatInput extends StatelessWidget {
  const ChatInput({
    super.key,
    required this.controller,
    required this.hintText,
    required this.compact,
    required this.isSending,
    required this.onSend,
    this.prompt,
  });

  final TextEditingController controller;
  final String hintText;
  final bool compact;
  final bool isSending;
  final VoidCallback onSend;
  final Widget? prompt;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final textStyle = softText(
      context,
      size: compact ? 14 : 16,
      weight: 500,
      color: colors.textPrimary,
    ).copyWith(height: compact ? 1.4 : 1.7);
    return ColoredBox(
      color: dark ? AppColors.talkComposer : colors.cardBg,
      child: SafeArea(
        top: false,
        minimum: EdgeInsets.fromLTRB(
          compact ? 8 : 18,
          compact ? 4 : 11,
          compact ? 8 : 18,
          compact ? 4 : 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (prompt != null) prompt!,
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    style: textStyle,
                    decoration: InputDecoration(
                      hintText: hintText,
                      hintMaxLines: 2,
                      hintStyle: textStyle.copyWith(
                        color: dark
                            ? AppColors.talkInputHint
                            : colors.textSecondary,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: dark ? AppColors.background : colors.inputFill,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: compact ? 9 : 14,
                      ),
                    ),
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => onSend(),
                    minLines: 1,
                    maxLines: compact ? 1 : 3,
                  ),
                ),
                const SizedBox(width: 9),
                ChatSendButton(sending: isSending, onSend: onSend),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
