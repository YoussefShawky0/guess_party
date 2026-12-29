import 'package:flutter/material.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/presentation/round/round_rules.dart';
import 'package:guess_party/features/game/presentation/round/round_stage.dart';
import 'package:guess_party/features/game/presentation/views/widgets/game_over_ranking.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

/// The result of one round, for both modes: who the imposter was, whether the
/// group caught them, and the ranking after the round. Each mode passes its
/// own [action].
class RoundResultView extends StatelessWidget {
  const RoundResultView({
    super.key,
    required this.round,
    required this.players,
    required this.playerScores,
    required this.totalRounds,
    required this.onLeave,
    required this.action,
  });

  final RoundInfo round;
  final List<Player> players;
  final Map<String, int> playerScores;
  final int totalRounds;
  final VoidCallback onLeave;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final title = l10n.roundResultTitle(round.roundNumber);
    final imposterId = round.imposterPlayerId;
    final character = round.character;

    final missingImposter = round.imposterRevealed && imposterId == null;

    if (round.phase != GamePhase.results ||
        character == null ||
        (imposterId == null && !missingImposter)) {
      return RoundLayout(
        stage: RoundStage(
          color: AppColors.stageHidden,
          title: title,
          step: 4,
          onLeave: onLeave,
        ),
        body: const Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    final caught = round.imposterCaught;
    // A player who left is no longer in the list: no face then.
    final imposter = players.where((p) => p.id == imposterId).firstOrNull;
    return RoundLayout(
      stage: RoundStage(
        color: AppColors.primary,
        // The wave is the imposter's colour; the ring and the words tell
        // caught from escaped.
        waveColor: imposter == null
            ? AppColors.primary
            : PlayerAvatar.backgroundFor(
                name: imposter.username,
                avatarId: AvatarCatalog.resolve(
                  imposter.avatarId,
                  seed: imposter.userId,
                ),
              ),
        title: title,
        step: 4,
        onLeave: onLeave,
        child: _Verdict(
          caught: caught,
          missingImposter: missingImposter,
          imposter: imposter,
          imposterVotes: round.voteCounts[imposterId] ?? 0,
          totalVotes: round.submittedVoteCount,
          word: character.displayName(
            Localizations.localeOf(context).languageCode,
          ),
        ),
      ),
      body: _Ranking(
        round: round,
        players: players,
        playerScores: playerScores,
        totalRounds: totalRounds,
      ),
      action: action,
    );
  }
}

class _Verdict extends StatelessWidget {
  const _Verdict({
    required this.caught,
    required this.missingImposter,
    required this.imposter,
    required this.imposterVotes,
    required this.totalVotes,
    required this.word,
  });

  final bool caught;
  final bool missingImposter;
  final Player? imposter;
  final int imposterVotes;
  final int totalVotes;
  final String word;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = GameTokens.of(context).spacing;
    final textTheme = Theme.of(context).textTheme;
    final imposter = this.imposter;
    return Column(
      children: [
        if (imposter != null) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Red crew figure: the imposter. Blue one: the group.
              _Mood(caught ? 'imposter_panic' : 'imposter_calm'),
              Container(
                key: const Key('result-imposter-ring'),
                padding: const EdgeInsets.all(6),
                // Red: caught. Green: got away. The thin white line keeps the ring
                // visible on a wave of its own colour. The words say it too.
                decoration: BoxDecoration(
                  color: caught ? AppColors.error : AppColors.success,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: PlayerAvatar(
                  key: const Key('result-imposter-face'),
                  name: imposter.username,
                  size: 112,
                  avatarId: AvatarCatalog.resolve(
                    imposter.avatarId,
                    seed: imposter.userId,
                  ),
                ),
              ),
              _Mood(caught ? 'tall_calm' : 'tall_shock'),
            ],
          ),
          SizedBox(height: spacing.md),
        ],
        Text(
          missingImposter
              ? l10n.roundImposterDeleted
              : caught
              ? l10n.roundImposterCaught
              : l10n.roundImposterEscaped,
          textAlign: TextAlign.center,
          style: textTheme.headlineMedium?.copyWith(color: Colors.white),
        ),
        if (imposter != null)
          Text(
            imposter.username,
            textAlign: TextAlign.center,
            style: textTheme.titleLarge?.copyWith(color: Colors.white),
          ),
        if (!missingImposter && totalVotes > 0) ...[
          SizedBox(height: spacing.xs),
          Text(
            l10n.roundImposterVotes(imposterVotes, totalVotes),
            textAlign: TextAlign.center,
            style: softText(context, size: 14, color: Colors.white),
          ),
        ],
        SizedBox(height: spacing.md),
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: spacing.lg,
            vertical: spacing.sm,
          ),
          decoration: const ShapeDecoration(
            color: Colors.black26,
            shape: StadiumBorder(),
          ),
          child: Text(
            l10n.roundWordWas(word),
            textAlign: TextAlign.center,
            style: textTheme.titleLarge?.copyWith(
              color: Colors.white,
              fontSize: 18,
            ),
          ),
        ),
      ],
    );
  }
}

/// A small crew figure beside the imposter's face. Decoration only.
class _Mood extends StatelessWidget {
  const _Mood(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => Flexible(
    child: Image.asset(
      'assets/images/crew/$name.png',
      height: 96,
      excludeFromSemantics: true,
    ),
  );
}

class _Ranking extends StatelessWidget {
  const _Ranking({
    required this.round,
    required this.players,
    required this.playerScores,
    required this.totalRounds,
  });

  final RoundInfo round;
  final List<Player> players;
  final Map<String, int> playerScores;
  final int totalRounds;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = GameTokens.of(context).spacing;
    final colors = AppColors.of(context);
    final gains = roundGains(players, round);
    final votes = round.voteCounts;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: spacing.md,
          children: [
            Text(
              l10n.roundRanking,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(color: colors.textPrimary),
            ),
            Text(
              l10n.roundAfterRounds(round.roundNumber, totalRounds),
              style: softText(context, size: 14, color: colors.textSecondary),
            ),
          ],
        ),
        SizedBox(height: spacing.sm),
        for (final (index, entry) in rankGameOverPlayers(
          players,
          playerScores,
        ).indexed) ...[
          if (index > 0) Divider(height: 1, color: colors.cardBorder),
          _RankRow(
            place: entry.place,
            player: entry.player,
            total: entry.score,
            gain: gains[entry.player.id] ?? 0,
            votes: votes[entry.player.id] ?? 0,
          ),
        ],
      ],
    );
  }
}

class _RankRow extends StatelessWidget {
  const _RankRow({
    required this.place,
    required this.player,
    required this.total,
    required this.gain,
    required this.votes,
  });

  final int place;
  final Player player;
  final int total;
  final int gain;

  /// Votes this player received in the round.
  final int votes;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = GameTokens.of(context);
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final gold = Theme.of(context).brightness == Brightness.dark
        ? AppColors.rewardGold
        : AppColors.warningDark;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: tokens.spacing.md),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text(
              '$place',
              key: Key('rank-${player.id}'),
              textAlign: TextAlign.center,
              style: textTheme.titleLarge?.copyWith(
                color: place == 1 ? gold : colors.textSecondary,
              ),
            ),
          ),
          SizedBox(width: tokens.spacing.sm),
          // The row is tall enough above and below; only the sides need room
          // for the frame.
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: PlayerAvatar.roomFor(40, player.frameId),
            ),
            child: PlayerAvatar(
              name: player.username,
              size: 40,
              avatarId: AvatarCatalog.resolve(
                player.avatarId,
                seed: player.userId,
              ),
              frameId: player.frameId,
            ),
          ),
          SizedBox(width: tokens.spacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  player.username,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleLarge?.copyWith(
                    fontSize: 16,
                    color:
                        player.nameColor.on(colors.background) ??
                        colors.textPrimary,
                  ),
                ),
                if (votes > 0)
                  Text(
                    l10n.voteCountPlural(votes),
                    key: Key('votes-${player.id}'),
                    style: softText(
                      context,
                      size: 12,
                      color: colors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          if (gain > 0) ...[
            SizedBox(width: tokens.spacing.sm),
            Semantics(
              label: l10n.roundGainSemantics(gain),
              excludeSemantics: true,
              child: Text(
                '+$gain',
                // Arabic would move the sign to the other side.
                textDirection: TextDirection.ltr,
                key: Key('gain-${player.id}'),
                style: textTheme.titleLarge?.copyWith(
                  fontSize: 16,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppColors.success
                      : AppColors.stageInnocent,
                ),
              ),
            ),
          ],
          SizedBox(width: tokens.spacing.sm),
          Text(
            '$total',
            style: textTheme.titleLarge?.copyWith(color: colors.textPrimary),
          ),
        ],
      ),
    );
  }
}
