import 'package:flutter/material.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/l10n/l10n.dart';

/// The text box and send button at the bottom of the chat.
class ChatInput extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final bool compact;
  final bool isSending;
  final VoidCallback onSend;

  const ChatInput({
    super.key,
    required this.controller,
    required this.hintText,
    required this.compact,
    required this.isSending,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(compact ? 8 : 12),
      decoration: BoxDecoration(color: AppColors.of(context).surfaceLight),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              style: softText(
                context,
                size: 16,
                color: AppColors.of(context).textPrimary,
              ),
              decoration: InputDecoration(
                hintText: hintText,
                hintMaxLines: 1,
                hintStyle: softText(
                  context,
                  size: 16,
                  color: AppColors.of(context).textMuted,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: AppColors.of(context).surface,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
              ),
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              minLines: 1,
              maxLines: 3,
            ),
          ),
          const SizedBox(width: 12),
          IconButton(
            onPressed: isSending ? null : onSend,
            icon: isSending
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.send_rounded, size: 20),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.of(context).textPrimary,
              padding: const EdgeInsets.all(12),
            ),
            tooltip: context.l10n.sendMessage,
          ),
        ],
      ),
    );
  }
}
