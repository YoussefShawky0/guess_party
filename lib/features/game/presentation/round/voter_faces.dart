import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// Four fit in one row of a 360 wide screen.
const double _cell = 74;

/// Who has voted, never for whom. With [voted] null every face is shown alike,
/// with no tick and no words: online when the server does not say, and on a
/// shared device once everyone has voted.
class VoterFaces extends StatelessWidget {
  const VoterFaces({super.key, required this.players, required this.voted});

  final List<Player> players;
  final Set<String>? voted;

  @override
  Widget build(BuildContext context) {
    final spacing = GameTokens.of(context).spacing;
    final gap = spacing.sm;
    return LayoutBuilder(
      builder: (context, box) {
        final fits = math.max(
          1,
          ((box.maxWidth + gap) / (_cell + gap)).floor(),
        );
        // Rows of about the same length: 5 faces make 3 and 2, not 4 and 1.
        final rows = (players.length / fits).ceil();
        final perRow = (players.length / math.max(rows, 1)).ceil();
        return Column(
          children: [
            for (var i = 0; i < players.length; i += perRow) ...[
              if (i > 0) SizedBox(height: spacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (
                    var j = i;
                    j < math.min(i + perRow, players.length);
                    j++
                  ) ...[
                    if (j > i) SizedBox(width: gap),
                    _VoterFace(
                      key: Key('voter-${players[j].id}'),
                      player: players[j],
                      state: voted?.contains(players[j].id),
                    ),
                  ],
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

class _VoterFace extends StatelessWidget {
  const _VoterFace({super.key, required this.player, required this.state});

  final Player player;

  /// Null: unknown. True: voted. False: still thinking.
  final bool? state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = GameTokens.of(context).spacing;
    final colors = AppColors.of(context);
    final status = switch (state) {
      null => null,
      true => l10n.voteFaceVoted,
      false => l10n.voteFaceThinking,
    };
    return Semantics(
      label: status == null ? player.username : '${player.username}, $status',
      excludeSemantics: true,
      child: SizedBox(
        width: _cell,
        child: Column(
          children: [
            Opacity(
              opacity: state == false ? 0.4 : 1,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  PlayerAvatar(
                    name: player.username,
                    size: 64,
                    avatarId: AvatarCatalog.resolve(
                      player.avatarId,
                      seed: player.userId,
                    ),
                  ),
                  if (state == true)
                    const PositionedDirectional(
                      bottom: -2,
                      end: -2,
                      child: _Tick(),
                    ),
                ],
              ),
            ),
            SizedBox(height: spacing.xs),
            Text(
              player.username,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: state == false
                    ? colors.textSecondary
                    : colors.textPrimary,
              ),
            ),
            if (status != null)
              Text(
                status,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: softText(context, size: 12, color: colors.textSecondary),
              ),
          ],
        ),
      ),
    );
  }
}

class _Tick extends StatelessWidget {
  const _Tick();

  @override
  Widget build(BuildContext context) => Container(
    width: 22,
    height: 22,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: AppColors.success,
      border: Border.all(color: AppColors.of(context).cardBg, width: 2),
    ),
    child: const Icon(Icons.check, size: 14, color: Colors.white),
  );
}
