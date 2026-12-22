import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

class LeaderboardListWidget extends StatelessWidget {
  /// Players ranked 4th and below, sorted by score descending.
  final List<Player> players;
  final Map<String, int> playerScores;

  /// Rank number offset (default 4 for the 4th place onward).
  final int startRank;

  /// Optional trailing control per player (Online Mode friend button).
  final Widget Function(Player player)? friendControlBuilder;

  const LeaderboardListWidget({
    super.key,
    required this.players,
    required this.playerScores,
    this.startRank = 4,
    this.friendControlBuilder,
  });

  @override
  Widget build(BuildContext context) {
    if (players.isEmpty) return const SizedBox();

    return Column(
      children: List.generate(players.length, (index) {
        final player = players[index];
        final rank = startRank + index;
        final score = playerScores[player.id] ?? 0;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.of(context).surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.of(context).cardBorder,
              width: 1,
            ),
          ),
          child: Row(
            children: [
              // Rank badge
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.of(context).surfaceLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    rank.toString().padLeft(2, '0'),
                    style: TextStyle(
                      color: AppColors.of(context).textSecondary,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              // Avatar
              PlayerAvatar(
                name: player.username,
                size: 48,
                avatarId: AvatarCatalog.resolve(
                  player.avatarId,
                  seed: player.userId,
                ),
              ),
              const SizedBox(width: 14),
              // Name + score
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      player.username,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.of(context).textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.l10n.scorePoints(score),
                      style: TextStyle(
                        color: AppColors.of(context).textMuted,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              if (friendControlBuilder != null) friendControlBuilder!(player),
            ],
          ),
        );
      }),
    );
  }
}
