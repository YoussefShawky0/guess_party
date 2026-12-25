part of '../cup_view.dart';

class _Body extends StatelessWidget {
  const _Body({
    required this.cup,
    required this.isLeaving,
    required this.share,
    required this.onLeave,
  });

  final CupDetail cup;
  final bool isLeaving;
  final ShareText share;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final leaders = cup.members
        .where((member) => member.place != null)
        .take(3)
        .toList();
    final podium =
        !cup.isFinished &&
            leaders.length == 3 &&
            leaders.any((member) => member.points > 0)
        ? leaders
        : const <CupMember>[];
    final others = cup.members.where((member) => !podium.contains(member));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CupStage(cup: cup, podium: podium),
        if (others.isNotEmpty) ...[
          const SizedBox(height: 20),
          Semantics(
            header: true,
            child: Text(
              l10n.cupStandingsTitle,
              style: Theme.of(context).textTheme.titleLarge!.copyWith(
                color: colors.textPrimary,
                fontSize: 17,
              ),
            ),
          ),
          const SizedBox(height: 9),
          for (final member in others) CupStandingRow(member: member),
        ],
        // A finished cup cannot be joined any more.
        if (!cup.isFinished) ...[
          SizedBox(height: tokens.spacing.sm),
          CupCodeCard(cupName: cup.name, code: cup.code, share: share),
        ],
        SizedBox(height: tokens.spacing.md),
        GameButton(
          key: const Key('cup-share-standings'),
          label: l10n.cupShareStandings,
          size: GameButtonSize.md,
          variant: GameButtonVariant.secondary,
          onPressed: () => share(
            standingsMessage(
              l10n,
              cup,
              formattedCode: formatFriendCode(cup.code),
            ),
          ),
        ),
        SizedBox(height: tokens.spacing.lg),
        Padding(
          key: const Key('cup-how-it-works'),
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.cupHowTitle,
                style: Theme.of(context).textTheme.titleLarge!.copyWith(
                  color: colors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              for (final text in [
                l10n.cupHowGames,
                l10n.cupHowPoints,
                l10n.cupHowBest,
                l10n.cupHowChampion,
                l10n.cupHowEnds,
              ])
                Padding(
                  padding: EdgeInsetsDirectional.only(top: tokens.spacing.sm),
                  child: Text(text, style: softText(context, size: 13)),
                ),
            ],
          ),
        ),
        SizedBox(height: tokens.spacing.lg),
        GameButton(
          key: const Key('cup-leave'),
          label: l10n.cupLeaveButton,
          size: GameButtonSize.md,
          variant: GameButtonVariant.secondary,
          isLoading: isLeaving,
          onPressed: isLeaving ? null : onLeave,
        ),
      ],
    );
  }
}
