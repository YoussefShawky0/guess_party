import 'package:flutter/material.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/victory_move.dart';

import 'game_over_header.dart';
import 'game_over_ranking.dart';
import 'leaderboard_list_widget.dart';
import 'podium_widget.dart';

/// The scrolling results: headline, podium, the rest of the table and the
/// [footer] pinned to the bottom when there is room.
class GameOverResults extends StatelessWidget {
  const GameOverResults({
    super.key,
    required this.standings,
    required this.online,
    required this.currentUserId,
    required this.friendControlBuilder,
    required this.footer,
    this.optionsBuilder,
  });

  final List<RankedPlayer> standings;

  /// Online Mode only: the friend controls get their room.
  final bool online;

  /// Already null in Shared-Device Mode.
  final String? currentUserId;
  final Widget Function(Player)? friendControlBuilder;
  final Widget footer;

  /// The ⋮ of a player (Online Mode only).
  final Widget? Function(Player)? optionsBuilder;

  @override
  Widget build(BuildContext context) {
    // Nobody scored: no podium, just the players.
    final hasWinner = standings.isNotEmpty && standings.first.score > 0;
    // Online Mode only: a Shared-Device seat never brings a dance or a name
    // colour.
    final seats = online
        ? standings
        : [
            for (final entry in standings)
              (
                player: entry.player.withoutExtras(),
                place: entry.place,
                score: entry.score,
              ),
          ];
    final ordered = online && hasWinner ? dancingWinnerFirst(seats) : seats;
    final dance =
        online &&
        hasWinner &&
        ordered.first.player.victoryMove == VictoryMove.pyramid;
    final top3 = hasWinner ? ordered.take(3).toList() : <RankedPlayer>[];
    final rest = ordered.skip(top3.length).toList();
    final headline = gameOverHeadline(
      context.l10n,
      standings,
      hasWinner: hasWinner,
    );

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: GameOverHeader(headline: headline)),
        if (top3.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 0),
              child: PodiumWidget(
                standings: top3,
                currentUserId: currentUserId,
                reserveFriendControl: online,
                dance: dance,
                friendControlBuilder: friendControlBuilder,
                optionsBuilder: optionsBuilder,
              ),
            ),
          ),
        if (rest.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 0),
              child: LeaderboardListWidget(
                standings: rest,
                showPlaces: hasWinner,
                currentUserId: currentUserId,
                reserveFriendControl: online,
                friendControlBuilder: friendControlBuilder,
                optionsBuilder: optionsBuilder,
              ),
            ),
          ),

        // ─── Back to Home button ──────────────────────────────────
        SliverFillRemaining(
          hasScrollBody: false,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
              child: footer,
            ),
          ),
        ),
      ],
    );
  }
}
