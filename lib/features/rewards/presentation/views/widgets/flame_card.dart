import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/rewards/domain/entities/rewards_snapshot.dart';
import 'package:guess_party/features/rewards/presentation/views/widgets/frame_tile.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:guess_party/shared/design/small_game_button.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// How long the flame picture stays once it is earned (the server decides;
/// this is only for the words).
const flameDays = 15;

/// Whole days left on [flame], counting a started day as a day.
int flameDaysLeft(RewardItem flame, DateTime serverNow) {
  final expiresAt = flame.expiresAt;
  if (expiresAt == null) return 0;
  final hours = expiresAt.difference(serverNow).inHours;
  return hours <= 0 ? 1 : (hours / 24).ceil();
}

/// The flame picture: how far the player is, or how long it is theirs, with
/// a button to use it or stop using it. [onToggle] is null while the answer
/// of the server is missing or a save is running.
class FlameCard extends StatelessWidget {
  const FlameCard({
    super.key,
    required this.snapshot,
    required this.playerName,
    required this.onToggle,
  });

  final RewardsSnapshot? snapshot;
  final String playerName;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final flame = snapshot?.item(RewardId.a49);
    final owned = flame != null && flame.owned;
    final inUse = owned && snapshot!.flameEquipped;
    final fraction = flame == null || flame.target == 0
        ? 0.0
        : flame.progress / flame.target;

    final String title;
    final String line;
    if (owned) {
      title = inUse ? l10n.framesFlameInUse : l10n.badgeYours;
      line = l10n.framesDaysLeft(flameDaysLeft(flame, snapshot!.serverNow));
    } else {
      title = l10n.framesFlameLockedTitle;
      line = l10n.framesFlameLockedHint(l10n.framesDays(flameDays));
    }
    final button = owned
        ? SmallGameButton(
            label: inUse ? l10n.framesFlameStop : l10n.framesFlameUse,
            onPressed: onToggle,
            primary: true,
          )
        : null;
    // The words are one spoken line; the button keeps its own.
    final text = Semantics(
      container: true,
      label: [
        title,
        line,
        if (!owned) l10n.framesLocked,
        // The bar is only a picture: the words say how far it is.
        if (!owned && flame != null && flame.target > 0)
          l10n.framesWeeksProgress(flame.progress, flame.target),
      ].join(', '),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: softText(
              context,
              size: 17,
              weight: 700,
              color: colors.textPrimary,
            ),
          ),
          Text(
            line,
            style: softText(context, size: 14, color: colors.textSecondary),
          ),
          if (!owned) ...[
            const SizedBox(height: 6),
            FramesProgressBar(fraction: fraction),
          ],
        ],
      ),
    );
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.2;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              spacing: 14,
              children: [
                PlayerAvatar(name: playerName, size: 58, avatarId: 'a49'),
                Expanded(child: text),
                if (button != null && !stacked) button,
              ],
            ),
            if (button != null && stacked)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: button,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
