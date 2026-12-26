import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/widgets/game_dialog.dart';

/// "Leave the game?" confirmation. Resolves to false when dismissed.
///
/// [leaveForeground] tints the "Leave" button label (null = theme default).
Future<bool> showLeaveGameDialog(
  BuildContext context, {
  Color? leaveForeground,
}) async {
  return await showDialog<bool>(
        context: context,
        builder: (ctx) => GameDialog(
          icon: Icon(
            Icons.warning_amber_rounded,
            color: AppColors.warning,
            size: 28,
          ),
          title: context.l10n.leaveGameTitle,
          message: context.l10n.leaveGameMessage,
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.of(context).textMuted,
              ),
              child: Text(context.l10n.stay),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: leaveForeground,
              ),
              child: Text(context.l10n.leave),
            ),
          ],
        ),
      ) ??
      false;
}

/// What the host chose in the Shared-Device leave dialog.
enum LocalLeaveChoice { stay, leave, endGame }

/// The Shared-Device "Leave the game?" dialog. With [canEndGame] it also
/// offers to end the game and show the scores; [endingGame] shows that
/// choice busy and locked. Resolves to [LocalLeaveChoice.stay] when
/// dismissed. The choices are stacked so long labels and large text fit.
Future<LocalLeaveChoice> showLocalLeaveGameDialog(
  BuildContext context, {
  required bool canEndGame,
  bool endingGame = false,
}) async {
  final l10n = context.l10n;
  const minSize = Size.fromHeight(48);
  return await showDialog<LocalLeaveChoice>(
        context: context,
        builder: (ctx) {
          final gap = GameTokens.of(ctx).spacing;
          return GameDialog(
            icon: Icon(
              Icons.warning_amber_rounded,
              color: AppColors.warning,
              size: 28,
            ),
            title: l10n.leaveGameTitle,
            message: l10n.leaveGameMessage,
            actions: const [],
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (canEndGame) ...[
                  GameButton(
                    key: const Key('local-leave-end-game'),
                    label: l10n.endGameShowScores,
                    variant: GameButtonVariant.reward,
                    size: GameButtonSize.md,
                    isLoading: endingGame,
                    onPressed: endingGame
                        ? null
                        : () => Navigator.of(ctx).pop(LocalLeaveChoice.endGame),
                  ),
                  SizedBox(height: gap.md),
                ],
                ElevatedButton(
                  key: const Key('local-leave-leave'),
                  onPressed: () =>
                      Navigator.of(ctx).pop(LocalLeaveChoice.leave),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.error,
                    minimumSize: minSize,
                  ),
                  child: Text(l10n.leave, textAlign: TextAlign.center),
                ),
                SizedBox(height: gap.xs),
                TextButton(
                  key: const Key('local-leave-stay'),
                  onPressed: () => Navigator.of(ctx).pop(LocalLeaveChoice.stay),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.of(ctx).textMuted,
                    minimumSize: minSize,
                  ),
                  child: Text(l10n.stay, textAlign: TextAlign.center),
                ),
              ],
            ),
          );
        },
      ) ??
      LocalLeaveChoice.stay;
}
