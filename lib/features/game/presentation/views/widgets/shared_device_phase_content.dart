import 'package:flutter/material.dart';
import 'package:guess_party/features/game/presentation/cubit/game_cubit.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';

import 'current_scores_card.dart';
import 'imposter_reveal_card.dart';
import 'voting_results_card.dart';

class SharedDeviceResultsContent extends StatelessWidget {
  final GameLoaded state;
  final bool isTablet;
  final bool isStartingNextRound;
  final VoidCallback onFinishGame;
  final VoidCallback onStartNextRound;

  const SharedDeviceResultsContent({
    super.key,
    required this.state,
    required this.isTablet,
    required this.isStartingNextRound,
    required this.onFinishGame,
    required this.onStartNextRound,
  });

  @override
  Widget build(BuildContext context) {
    final gameState = state.gameState;
    final round = gameState.currentRound;
    final imposterId = round.imposterPlayerId;
    if (imposterId == null || round.character == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final imposter = gameState.players
        .where((player) => player.id == imposterId)
        .firstOrNull;
    if (imposter == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final maxVotes = round.voteCounts.values.fold<int>(
      0,
      (maximum, count) => count > maximum ? count : maximum,
    );
    final leaders = round.voteCounts.entries
        .where((entry) => maxVotes > 0 && entry.value == maxVotes)
        .toList(growable: false);
    final mostVotedId = leaders.length == 1 ? leaders.single.key : null;
    final mostVotedPlayer = gameState.players
        .where((player) => player.id == mostVotedId)
        .firstOrNull;

    return Column(
      key: const Key('shared-device-results-content'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ImposterRevealCard(
          imposter: imposter,
          imposterCaught: mostVotedId == imposterId,
        ),
        SizedBox(height: isTablet ? 24 : 16),
        VotingResultsCard(
          voteCounts: round.voteCounts,
          players: gameState.players,
          imposterPlayerId: imposterId,
          mostVotedPlayer: mostVotedPlayer,
          maxVotes: maxVotes,
        ),
        SizedBox(height: isTablet ? 24 : 16),
        CurrentScoresCard(
          players: gameState.players,
          playerScores: gameState.playerScores,
          imposterPlayerId: imposterId,
        ),
        SizedBox(height: isTablet ? 32 : 24),
        GameButton(
          key: const Key('shared-device-results-action'),
          variant: gameState.isLastRound
              ? GameButtonVariant.reward
              : GameButtonVariant.primary,
          onPressed: gameState.isLastRound
              ? onFinishGame
              : (isStartingNextRound ? null : onStartNextRound),
          icon: Icon(
            gameState.isLastRound
                ? Icons.leaderboard_rounded
                : Icons.navigate_next,
          ),
          label: gameState.isLastRound
              ? context.l10n.viewFinalLeaderboard
              : (isStartingNextRound
                    ? context.l10n.creatingRound
                    : context.l10n.startNextRound),
        ),
      ],
    );
  }
}
