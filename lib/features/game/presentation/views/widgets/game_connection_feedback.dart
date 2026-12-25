import 'package:flutter/material.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/l10n/l10n.dart';

/// Shows the reconnecting notice under the game, never on top of it: the
/// bottom of a round screen holds the main button or the chat input.
class GameConnectionFeedback extends StatelessWidget {
  final bool isReconnecting;
  final Widget child;

  const GameConnectionFeedback({
    super.key,
    required this.isReconnecting,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(child: child),
        if (isReconnecting)
          SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Container(
              key: const Key('game-reconnecting-feedback'),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.95),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.of(context).textPrimary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      context.l10n.reconnectingToGame,
                      // One line: with the keyboard open every pixel counts.
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: softText(
                        context,
                        size: 14,
                        weight: 600,
                        color: AppColors.of(context).textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
