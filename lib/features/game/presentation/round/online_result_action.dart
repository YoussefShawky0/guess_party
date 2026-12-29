import 'package:flutter/material.dart';
import 'package:guess_party/features/game/presentation/round/online_waiting_note.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';

/// The action under the online round result. Only the host moves the game on;
/// everyone else sees what they are waiting for.
class OnlineResultAction extends StatelessWidget {
  const OnlineResultAction({
    super.key,
    required this.isHost,
    required this.isLastRound,
    required this.onNextRound,
    required this.onGameEnd,
    this.nextRoundBlocked = false,
  });

  final bool isHost;
  final bool isLastRound;
  final bool nextRoundBlocked;
  final VoidCallback onNextRound;
  final VoidCallback onGameEnd;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (!isHost) {
      return OnlineWaitingNote(
        text: isLastRound
            ? l10n.waitingForHostLeaderboard
            : l10n.waitingForHostNextRound,
      );
    }
    if (isLastRound) {
      return GameButton(
        key: const Key('results-view-leaderboard'),
        label: l10n.viewFinalLeaderboard,
        variant: GameButtonVariant.reward,
        onPressed: onGameEnd,
      );
    }
    final nextRound = GameButton(
      key: const Key('results-next-round'),
      label: l10n.roundNext,
      onPressed: onNextRound,
    );
    if (!nextRoundBlocked) return nextRound;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.roundNeedsMorePlayers, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        nextRound,
        const SizedBox(height: 8),
        GameButton(
          key: const Key('results-finish-game'),
          label: l10n.roundEndGame,
          variant: GameButtonVariant.reward,
          onPressed: onGameEnd,
        ),
      ],
    );
  }
}
