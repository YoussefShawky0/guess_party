import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/game/presentation/feedback/game_feedback_listener.dart';
import 'package:guess_party/features/game/presentation/round/online_skip_confirm.dart';
import 'package:guess_party/features/game/presentation/round/round_countdown.dart';
import 'package:guess_party/features/game/presentation/round/round_stage.dart';
import 'package:guess_party/l10n/l10n.dart';

/// Online hints: a fixed stage (the word card and the time) with the chat
/// filling the rest. The chat input is where hints are written.
///
/// This cannot use [RoundLayout]: that one scrolls, and the chat needs a
/// bounded height of its own.
class OnlineHintsView extends StatelessWidget {
  const OnlineHintsView({
    super.key,
    required this.roundNumber,
    required this.totalRounds,
    required this.phaseEndTime,
    required this.onTimeUp,
    required this.onLeave,
    required this.wordCard,
    required this.chat,
    required this.onVoteNow,
    required this.compact,
  });

  final int roundNumber;
  final int totalRounds;
  final DateTime phaseEndTime;
  final VoidCallback onTimeUp;
  final VoidCallback onLeave;
  final Widget wordCard;
  final Widget chat;

  /// Host only; null for everyone else.
  final VoidCallback? onVoteNow;

  /// Little height is left: drop the host button.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final spacing = GameTokens.of(context).spacing;
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RoundStage(
          color: AppColors.stageTalk,
          title: l10n.roundOf(roundNumber, totalRounds),
          onLeave: onLeave,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: wordCard),
              SizedBox(width: spacing.md),
              RoundCountdown(
                phaseEndTime: phaseEndTime,
                onTimeUp: onTimeUp,
                onSecond: (seconds) => playTickIfDue(context, seconds),
                builder: (context, seconds) => Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.roundTime,
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: Colors.white70),
                    ),
                    RoundTimerPill(remainingSeconds: seconds),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: SafeArea(
            top: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  children: [
                    Expanded(child: chat),
                    // Hidden while space is short (the keyboard is open): the
                    // card, the messages and the input come first.
                    if (onVoteNow != null && !compact)
                      TextButton(
                        key: const Key('online-host-skip-control'),
                        onPressed: () async {
                          final confirmed = await confirmOnlineSkip(
                            context,
                            title: l10n.skipHints,
                            message: l10n.skipHintsConfirmation,
                          );
                          if (!context.mounted || !confirmed) return;
                          onVoteNow!();
                        },
                        child: Text(l10n.roundVoteNow),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
