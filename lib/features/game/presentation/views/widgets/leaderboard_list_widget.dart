import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/l10n/l10n.dart';

import 'game_over_control_slot.dart';
import 'game_over_player.dart';
import 'game_over_ranking.dart';

class LeaderboardListWidget extends StatelessWidget {
  const LeaderboardListWidget({
    super.key,
    required this.standings,
    required this.currentUserId,
    required this.reserveFriendControl,
    this.showPlaces = true,
    this.friendControlBuilder,
    this.optionsBuilder,
  });

  final List<RankedPlayer> standings;

  /// False when nobody scored: a list of "1"s would say nothing.
  final bool showPlaces;
  final String? currentUserId;
  final bool reserveFriendControl;
  final Widget Function(Player player)? friendControlBuilder;

  /// The ⋮ of a player; null result for me. Online Mode only.
  final Widget? Function(Player player)? optionsBuilder;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [for (final entry in standings) _row(context, entry)],
    );
  }

  Widget _row(BuildContext context, RankedPlayer entry) {
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final player = entry.player;
    final isMe = currentUserId != null && player.userId == currentUserId;
    return Container(
      margin: EdgeInsetsDirectional.only(bottom: tokens.spacing.sm),
      padding: EdgeInsetsDirectional.symmetric(
        horizontal: tokens.spacing.sm,
        vertical: tokens.spacing.xs,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(tokens.radius.md),
        border: Border.all(
          color: isMe ? AppColors.primaryLight : colors.cardBorder,
          width: isMe ? 2 : 1,
        ),
      ),
      constraints: const BoxConstraints(minHeight: 56),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              label: gameOverPlayerLabel(
                context,
                entry,
                isMe,
                showPlace: showPlaces,
              ),
              excludeSemantics: true,
              child: Row(
                children: [
                  if (showPlaces) ...[
                    SizedBox(
                      width: 26,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '${entry.place}',
                          style: Theme.of(
                            context,
                          ).textTheme.headlineSmall?.copyWith(fontSize: 18),
                        ),
                      ),
                    ),
                    SizedBox(width: tokens.spacing.xs),
                  ],
                  GameOverAvatar(entry: entry, size: 40),
                  SizedBox(width: tokens.spacing.sm),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final name = Text(
                          player.username,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                fontSize: 16,
                                color: player.nameColor.on(colors.surface),
                              ),
                        );
                        if (!isMe) return name;
                        if (constraints.maxWidth < 96 &&
                            MediaQuery.textScalerOf(context).scale(16) > 24) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [name, const GameOverYouTag()],
                          );
                        }
                        return Row(
                          children: [
                            Flexible(child: name),
                            SizedBox(width: tokens.spacing.sm),
                            const GameOverYouTag(),
                          ],
                        );
                      },
                    ),
                  ),
                  SizedBox(width: tokens.spacing.xs),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 86),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        context.l10n.scorePoints(entry.score),
                        style: Theme.of(
                          context,
                        ).textTheme.titleLarge?.copyWith(fontSize: 15),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (reserveFriendControl)
            GameOverControlSlot(
              friend: friendControlBuilder?.call(player),
              options: optionsBuilder?.call(player),
              reserveOptions: optionsBuilder != null,
            ),
        ],
      ),
    );
  }
}
