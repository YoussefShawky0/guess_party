import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:guess_party/shared/design/soft_text.dart';

import 'round_countdown.dart';
import 'round_rules.dart';
import 'round_stage.dart';

class SharedHintsView extends StatelessWidget {
  const SharedHintsView({
    super.key,
    required this.round,
    required this.players,
    required this.totalRounds,
    required this.roundDuration,
    required this.onLeave,
    required this.onFinishTalking,
    required this.onTimeUp,
    required this.onSecond,
  });

  final RoundInfo round;
  final List<Player> players;
  final int totalRounds;
  final int roundDuration;
  final VoidCallback onLeave;
  final VoidCallback? onFinishTalking;
  final VoidCallback onTimeUp;
  final ValueChanged<int> onSecond;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = GameTokens.of(context).spacing;
    final headings = Theme.of(context).textTheme;
    final order = speakingOrder(players, round.roundNumber);
    final columns = order.length.clamp(1, 5);
    return RoundLayout(
      stage: RoundStage(
        color: AppColors.stageTalk,
        title: l10n.roundOf(round.roundNumber, totalRounds),
        onLeave: onLeave,
        child: Column(
          children: [
            RoundCountdown(
              phaseEndTime: round.phaseEndTime,
              onTimeUp: onTimeUp,
              onSecond: onSecond,
              builder: (context, seconds) => RoundTimerRing(
                remainingSeconds: seconds,
                totalSeconds: roundDuration,
                size: players.length > 5 ? 160 : 190,
              ),
            ),
            SizedBox(height: spacing.md),
            Text(
              l10n.roundTalkTitle,
              textAlign: TextAlign.center,
              style: headings.headlineMedium?.copyWith(color: Colors.white),
            ),
            SizedBox(height: spacing.xs),
            Text(l10n.roundTalkHelp, textAlign: TextAlign.center),
          ],
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.roundSpeakingOrder, style: headings.titleLarge),
          SizedBox(height: spacing.md),
          LayoutBuilder(
            builder: (context, constraints) => Wrap(
              spacing: spacing.sm,
              runSpacing: spacing.md,
              children: [
                for (final (index, player) in order.indexed)
                  SizedBox(
                    width:
                        (constraints.maxWidth - spacing.sm * (columns - 1)) /
                        columns,
                    child: _Speaker(
                      player: player,
                      starts: index == 0,
                      size: columns < 5 ? 56 : 44,
                    ),
                  ),
              ],
            ),
          ),
          // More players need the room themselves.
          if (order.length <= 5) ...[
            SizedBox(height: spacing.xl),
            Image.asset(
              'assets/images/crew/group.png',
              height: 104,
              excludeFromSemantics: true,
            ),
          ],
        ],
      ),
      action: GameButton(
        label: l10n.roundFinishTalking,
        onPressed: onFinishTalking,
      ),
    );
  }
}

class _Speaker extends StatelessWidget {
  const _Speaker({
    required this.player,
    required this.starts,
    required this.size,
  });

  final Player player;
  final bool starts;
  final double size;

  @override
  Widget build(BuildContext context) {
    final spacing = GameTokens.of(context).spacing;
    return Opacity(
      opacity: starts ? 1 : 0.75,
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(spacing.xs / 2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: starts ? AppColors.rewardGold : Colors.transparent,
                width: 3,
              ),
            ),
            child: PlayerAvatar(
              name: player.username,
              size: size,
              avatarId: AvatarCatalog.resolve(
                player.avatarId,
                seed: player.userId,
              ),
            ),
          ),
          SizedBox(height: spacing.xs),
          Text(
            player.username,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: softText(
              context,
              size: 15,
              weight: 600,
              color: AppColors.of(context).textPrimary,
            ),
          ),
          if (starts)
            Text(
              context.l10n.roundStarts,
              textAlign: TextAlign.center,
              style: softText(
                context,
                size: 13,
                weight: 600,
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.rewardGold
                    : AppColors.warningDark,
              ),
            ),
        ],
      ),
    );
  }
}
