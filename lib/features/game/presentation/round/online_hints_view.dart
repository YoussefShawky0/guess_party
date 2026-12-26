import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/game/presentation/feedback/game_feedback_listener.dart';
import 'package:guess_party/features/game/presentation/round/online_skip_confirm.dart';
import 'package:guess_party/features/game/presentation/round/round_countdown.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/soft_text.dart';

class OnlineHintsView extends StatelessWidget {
  const OnlineHintsView({
    super.key,
    required this.roundNumber,
    required this.totalRounds,
    required this.phaseEndTime,
    required this.onTimeUp,
    required this.onLeave,
    required this.wordCard,
    required this.onVoteNow,
    required this.compact,
    this.playerRow,
  });

  final int roundNumber;
  final int totalRounds;
  final DateTime phaseEndTime;
  final VoidCallback onTimeUp;
  final VoidCallback onLeave;
  final Widget wordCard;
  final Widget? playerRow;
  final VoidCallback? onVoteNow;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final timer = RoundCountdown(
      phaseEndTime: phaseEndTime,
      onTimeUp: onTimeUp,
      onSecond: (seconds) => playTickIfDue(context, seconds),
      builder: (context, seconds) =>
          _TalkTimer(seconds: seconds, compact: compact),
    );
    if (compact) {
      return Material(
        color: AppColors.stageTalk,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(18)),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
            child: Semantics(
              label: l10n.roundOf(roundNumber, totalRounds),
              child: Row(
                children: [
                  _TalkStageButton(
                    key: const Key('round-leave'),
                    icon: Icons.arrow_back,
                    tooltip: l10n.leave,
                    onPressed: onLeave,
                  ),
                  Expanded(child: wordCard),
                  const SizedBox(width: 6),
                  timer,
                ],
              ),
            ),
          ),
        ),
      );
    }
    return Material(
      color: AppColors.stageTalk,
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(34)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 16, 28, 4),
              child: Row(
                children: [
                  _TalkStageButton(
                    key: const Key('round-leave'),
                    icon: Icons.arrow_back,
                    tooltip: l10n.leave,
                    onPressed: onLeave,
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        l10n.roundOf(roundNumber, totalRounds),
                        textAlign: TextAlign.center,
                        style: softText(
                          context,
                          size: 19,
                          weight: 700,
                          color: AppColors.textPrimary,
                        ).copyWith(height: 1.15),
                      ),
                    ),
                  ),
                  if (onVoteNow != null)
                    _TalkStageButton(
                      key: const Key('online-host-skip-control'),
                      icon: Icons.how_to_vote_outlined,
                      tooltip: l10n.roundVoteNow,
                      onPressed: () async {
                        final confirmed = await confirmOnlineSkip(
                          context,
                          title: l10n.skipHints,
                          message: l10n.skipHintsConfirmation,
                        );
                        if (!context.mounted || !confirmed) return;
                        onVoteNow!();
                      },
                    )
                  else
                    const SizedBox(width: 48),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: wordCard),
                    const SizedBox(width: 10),
                    timer,
                  ],
                ),
              ),
            ),
            if (playerRow != null) ...[
              const SizedBox(height: 12),
              SizedBox(width: double.infinity, child: playerRow),
            ],
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _TalkTimer extends StatelessWidget {
  const _TalkTimer({required this.seconds, required this.compact});

  final int seconds;
  final bool compact;

  @override
  Widget build(BuildContext context) => Container(
    constraints: BoxConstraints(minWidth: compact ? 56 : 82),
    alignment: Alignment.center,
    padding: EdgeInsets.symmetric(horizontal: compact ? 7 : 14),
    decoration: BoxDecoration(
      color: AppColors.talkTimerFace,
      borderRadius: BorderRadius.circular(compact ? 12 : 18),
      border: Border.all(color: AppColors.rewardGold, width: compact ? 2 : 4),
    ),
    child: Text(
      formatRoundTime(seconds),
      textDirection: TextDirection.ltr,
      style: softText(
        context,
        size: compact ? 13 : 27,
        weight: 800,
        color: AppColors.textDark,
      ),
    ),
  );
}

class _TalkStageButton extends StatelessWidget {
  const _TalkStageButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    constraints: const BoxConstraints.tightFor(width: 48, height: 48),
    padding: EdgeInsets.zero,
    onPressed: onPressed,
    tooltip: tooltip,
    icon: Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 19, color: AppColors.textPrimary),
    ),
  );
}
