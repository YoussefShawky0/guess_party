import 'package:flutter/material.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/cups/presentation/cup_text.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

import 'game_over_ranking.dart';

String gameOverPlayerLabel(
  BuildContext context,
  RankedPlayer entry,
  bool isMe, {
  bool showPlace = true,
}) {
  final l10n = context.l10n;
  final name = isolate(entry.player.username);
  final who = isMe ? '$name (${l10n.gameOverYou})' : name;
  final points = l10n.scorePoints(entry.score);
  return showPlace
      ? l10n.gameOverPlaceSemantics(who, entry.place, points)
      : '$who, $points';
}

class GameOverYouTag extends StatelessWidget {
  const GameOverYouTag({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = GameTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.primaryFace,
        borderRadius: BorderRadius.circular(tokens.radius.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
        child: Text(
          context.l10n.gameOverYou,
          style: softText(
            context,
            size: 12,
            weight: 700,
            color: tokens.primaryOn,
          ),
        ),
      ),
    );
  }
}

class GameOverAvatar extends StatelessWidget {
  const GameOverAvatar({super.key, required this.entry, required this.size});

  final RankedPlayer entry;
  final double size;

  @override
  Widget build(BuildContext context) {
    final player = entry.player;
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final avatarId = AvatarCatalog.resolve(
      player.avatarId,
      seed: player.userId,
    );
    // A frame takes the place of the medal ring, and the face shrinks so the
    // whole stays [size]. The place is shown by the podium and the number.
    if (PlayerAvatar.framedIn(size, player.frameId)) {
      return PlayerAvatar(
        name: player.username,
        avatarId: avatarId,
        size: size,
        frameId: player.frameId,
        fitFrame: true,
      );
    }
    final ring = switch (entry.place) {
      1 when entry.score > 0 => tokens.reward.gold,
      2 => AppColors.silverMedal,
      3 => AppColors.bronzeMedal,
      _ => colors.cardBorder,
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        shape: BoxShape.circle,
        border: Border.all(color: ring, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: PlayerAvatar(
          name: player.username,
          avatarId: avatarId,
          size: size - 6,
        ),
      ),
    );
  }
}
