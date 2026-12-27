import 'package:flutter/material.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/dashed_outline.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

/// Faces to choose a suspect from. Shows no vote counts: they are secret until
/// the result. The caller confirms the choice with its own button.
///
/// With nothing picked every card has a blue outline: these are the things to
/// press. After a pick the chosen card is gold with a tick and the others calm
/// down but stay pressable. While [onSelect] is null (a vote is being sent)
/// nothing looks pressable.
class SuspectGrid extends StatelessWidget {
  const SuspectGrid({
    super.key,
    required this.candidates,
    required this.selectedId,
    required this.onSelect,
  });

  /// Everyone who can be chosen: the voter is already left out.
  final List<Player> candidates;
  final String? selectedId;

  /// Null while a vote is being sent.
  final ValueChanged<String>? onSelect;

  @override
  Widget build(BuildContext context) {
    final gap = GameTokens.of(context).spacing.md;
    final columns = candidates.length <= 3 ? 2 : 3;
    final cells = <Widget>[
      for (final player in candidates)
        _SuspectTile(
          key: Key('suspect-${player.id}'),
          player: player,
          large: columns == 2,
          selected: player.id == selectedId,
          anySelected: selectedId != null,
          onTap: onSelect == null ? null : () => onSelect!(player.id),
        ),
      // Three faces in two columns leave a hole: say why it is empty.
      if (candidates.length == 3) const _OwnSeat(),
    ];

    return Column(
      children: [
        for (var i = 0; i < cells.length; i += columns) ...[
          if (i > 0) SizedBox(height: gap),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var j = i; j < i + columns; j++) ...[
                  if (j > i) SizedBox(width: gap),
                  Expanded(
                    child: j < cells.length ? cells[j] : const SizedBox(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _SuspectTile extends StatelessWidget {
  const _SuspectTile({
    super.key,
    required this.player,
    required this.large,
    required this.selected,
    required this.anySelected,
    required this.onTap,
  });

  final Player player;
  final bool large;
  final bool selected;
  final bool anySelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = GameTokens.of(context);
    final colors = AppColors.of(context);
    final radius = BorderRadius.circular(tokens.radius.md);
    final invites = onTap != null && !anySelected;
    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      label: player.username,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: colors.cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected
                ? AppColors.rewardGold
                : invites
                ? AppColors.primaryLight
                : colors.cardBorder,
            width: selected
                ? 3
                : invites
                ? 2.5
                : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            // The card's content is centred; the badge is the only thing placed.
            alignment: Alignment.center,
            children: [
              Opacity(
                opacity: anySelected && !selected ? 0.7 : 1,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: tokens.spacing.sm,
                    vertical: tokens.spacing.md,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      PlayerAvatar(
                        name: player.username,
                        size: large ? 72 : 56,
                        avatarId: AvatarCatalog.resolve(
                          player.avatarId,
                          seed: player.userId,
                        ),
                        frameId: player.frameId,
                        fitFrame: true,
                      ),
                      SizedBox(height: tokens.spacing.sm),
                      Text(
                        player.username,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontSize: large ? 18 : 15,
                          color: colors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (selected)
                PositionedDirectional(
                  top: tokens.spacing.sm,
                  end: tokens.spacing.sm,
                  child: const _TickBadge(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TickBadge extends StatelessWidget {
  const _TickBadge();

  @override
  Widget build(BuildContext context) => Container(
    width: 24,
    height: 24,
    decoration: const BoxDecoration(
      shape: BoxShape.circle,
      color: AppColors.rewardGold,
    ),
    child: const Icon(Icons.check, size: 16, color: AppColors.background),
  );
}

class _OwnSeat extends StatelessWidget {
  const _OwnSeat();

  @override
  Widget build(BuildContext context) {
    final tokens = GameTokens.of(context);
    final colors = AppColors.of(context);
    return CustomPaint(
      painter: DashedOutline(
        color: colors.cardBorder,
        radius: tokens.radius.md,
      ),
      child: Container(
        alignment: Alignment.center,
        padding: EdgeInsets.all(tokens.spacing.md),
        child: Text(
          context.l10n.cannotVoteForSelf,
          textAlign: TextAlign.center,
          style: softText(context, size: 14, color: colors.textSecondary),
        ),
      ),
    );
  }
}
