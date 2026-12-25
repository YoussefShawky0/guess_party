part of '../friend_history_view.dart';

class _HistoryBody extends StatelessWidget {
  const _HistoryBody({required this.history, required this.me});

  final FriendHistory history;
  final FriendPerson me;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = GameTokens.of(context);
    final friend = history.friend;
    final stageCaptionColor = Theme.of(context).brightness == Brightness.dark
        ? AppColors.textSecondary
        : null;

    void createRoom() => context.push(AppRoutes.createRoom);

    if (history.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HistoryStage(
            child: HistoryColumns(me: me, friend: friend),
          ),
          SizedBox(height: tokens.spacing.xl),
          HistoryEmpty(
            title: l10n.friendHistoryEmptyTitle,
            buttonLabel: l10n.friendHistoryCreateRoom,
            onPressed: createRoom,
          ),
        ],
      );
    }

    final latest = history.recent.first;
    final byHigherScore = history.comparableGames >= 3;
    final title = byHigherScore
        ? l10n.friendHistoryHigherScoreTitle
        : history.games == 1
        ? l10n.friendHistoryFirstGameTitle
        : l10n.friendHistoryLatestGameTitle;
    final int? mine = byHigherScore
        ? history.aheadMe
        : (latest.comparable ? latest.myScore : null);
    final int? theirs = byHigherScore
        ? history.aheadFriend
        : (latest.comparable ? latest.friendScore : null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HistoryStage(
          key: const Key('friend-history-headline'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge!.copyWith(
                  color: AppColors.of(context).textPrimary,
                  fontSize: 17,
                ),
              ),
              SizedBox(height: tokens.spacing.md),
              HistoryColumns(
                me: me,
                friend: friend,
                myNumber: mine,
                friendNumber: theirs,
              ),
              SizedBox(height: tokens.spacing.md),
              if (!byHigherScore)
                HistoryGameFacts(game: latest, color: stageCaptionColor)
              else if (history.level > 0)
                HistoryMutedText(
                  key: const Key('friend-history-tied'),
                  l10n.friendHistoryTiedGames(history.level),
                  color: stageCaptionColor,
                ),
            ],
          ),
        ),
        if (history.friendImposterRounds > 0) ...[
          SizedBox(height: tokens.spacing.md),
          HistoryCard(
            key: const Key('friend-history-identified'),
            child: Text(
              // Isolated so a name in the other script cannot reorder the
              // sentence around it.
              l10n.friendHistoryIdentified(
                '\u2068${friend.displayName}\u2069',
                history.identified,
                history.friendImposterRounds,
              ),
              style: softText(context, size: 13),
            ),
          ),
        ],
        SizedBox(height: tokens.spacing.md),
        HistoryStat(
          key: const Key('friend-history-games'),
          value: history.games,
          label: l10n.friendHistoryGamesTogether,
        ),
        HistoryStat(
          key: const Key('friend-history-rounds'),
          value: history.rounds,
          label: l10n.friendHistoryRoundsTogether,
        ),
        if (history.games > 1) ...[
          SizedBox(height: tokens.spacing.xl),
          Text(
            l10n.friendHistoryRecentTitle,
            style: Theme.of(context).textTheme.titleLarge!.copyWith(
              color: AppColors.of(context).textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: tokens.spacing.sm),
          for (final game in history.recent)
            HistoryRecentRow(game: game, me: me, friend: friend),
        ],
        SizedBox(height: tokens.spacing.lg),
        GameButton(
          key: const Key('friend-history-play'),
          label: l10n.friendHistoryPlayAgain,
          size: GameButtonSize.md,
          onPressed: createRoom,
        ),
      ],
    );
  }
}
