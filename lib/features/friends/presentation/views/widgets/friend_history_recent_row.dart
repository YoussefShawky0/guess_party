part of 'friend_history_widgets.dart';

class HistoryRecentRow extends StatelessWidget {
  const HistoryRecentRow({
    super.key,
    required this.game,
    required this.me,
    required this.friend,
  });

  final FriendHistoryGame game;
  final FriendPerson me;
  final FriendPerson friend;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        vertical: 9,
        horizontal: 2,
      ),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: colors.cardBorder.withValues(alpha: .5)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  _categoryLabel(context, game.category),
                  style: Theme.of(context).textTheme.titleLarge!.copyWith(
                    color: colors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              SizedBox(width: tokens.spacing.sm),
              Text(
                _dateLabel(context, game.playedAt),
                style: softText(context, size: 13),
              ),
            ],
          ),
          Text(
            l10n.friendHistoryRounds(game.sharedRounds),
            style: softText(context, size: 13),
          ),
          SizedBox(height: tokens.spacing.xs),
          if (game.comparable)
            Row(
              children: [
                Expanded(
                  child: _ScorePair(name: me.displayName, score: game.myScore),
                ),
                SizedBox(width: tokens.spacing.md),
                Expanded(
                  child: _ScorePair(
                    name: friend.displayName,
                    score: game.friendScore,
                  ),
                ),
              ],
            )
          else
            Text(
              l10n.friendHistoryDifferentRounds,
              style: softText(context, size: 13),
            ),
        ],
      ),
    );
  }
}

class _ScorePair extends StatelessWidget {
  const _ScorePair({required this.name, required this.score});

  final String name;
  final int? score;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Row(
      children: [
        // Not Expanded: the score stays next to its own name.
        Flexible(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: softText(context, size: 13),
          ),
        ),
        SizedBox(width: GameTokens.of(context).spacing.sm),
        Text(
          '$score',
          style: Theme.of(context).textTheme.titleLarge!.copyWith(
            color: colors.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class HistoryStat extends StatelessWidget {
  const HistoryStat({super.key, required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return HistoryCard(
      child: Row(
        children: [
          Expanded(child: Text(label, style: softText(context, size: 13))),
          const SizedBox(width: 12),
          Text(
            '$value',
            style: Theme.of(context).textTheme.headlineSmall!.copyWith(
              color: colors.textPrimary,
              fontSize: 22,
            ),
          ),
        ],
      ),
    );
  }
}

class HistoryEmpty extends StatelessWidget {
  const HistoryEmpty({
    super.key,
    required this.title,
    required this.buttonLabel,
    required this.onPressed,
  });

  final String title;
  final String buttonLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    return Column(
      key: const Key('friend-history-empty'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(Icons.history_rounded, size: 48, color: colors.textMuted),
        SizedBox(height: tokens.spacing.md),
        Text(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge!.copyWith(
            color: colors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: tokens.spacing.lg),
        GameButton(
          key: const Key('friend-history-create-room'),
          label: buttonLabel,
          size: GameButtonSize.md,
          onPressed: onPressed,
        ),
      ],
    );
  }
}
