import 'package:flutter/material.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

/// Everyone's face, all alike: nothing here hints at who got votes.
class RoundFaces extends StatelessWidget {
  const RoundFaces({super.key, required this.players});

  final List<Player> players;

  @override
  Widget build(BuildContext context) {
    final spacing = GameTokens.of(context).spacing;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: spacing.lg),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: spacing.lg,
        runSpacing: spacing.lg,
        children: [
          for (final player in players)
            SizedBox(
              width: 88,
              child: Column(
                children: [
                  PlayerAvatar(
                    name: player.username,
                    size: 72,
                    avatarId: AvatarCatalog.resolve(
                      player.avatarId,
                      seed: player.userId,
                    ),
                  ),
                  SizedBox(height: spacing.xs),
                  Text(
                    player.username,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
