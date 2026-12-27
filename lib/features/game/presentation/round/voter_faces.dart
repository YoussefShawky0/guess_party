import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// Four fit in one row of a 360 wide screen.
const double _cell = 74;
const double _face = 64;

FrameId _frameOf(Player player) => player.frameId;

/// Who has voted, never for whom. With [voted] null every face is shown alike,
/// with no tick and no words: online when the server does not say, and on a
/// shared device once everyone has voted.
class VoterFaces extends StatelessWidget {
  const VoterFaces({
    super.key,
    required this.players,
    required this.voted,
    this.frameOf = _frameOf,
  });

  final List<Player> players;
  final Set<String>? voted;

  /// The frame around a player's face.
  final FrameId Function(Player player) frameOf;

  @override
  Widget build(BuildContext context) {
    final spacing = GameTokens.of(context).spacing;
    final gap = spacing.sm;
    // One player's frame makes room for everyone, so the faces stay in line.
    final room = players
        .map((player) => PlayerAvatar.roomFor(_face, frameOf(player)))
        .fold(0.0, math.max);
    final cell = _cell + math.max(0, 2 * room - (_cell - _face));
    return LayoutBuilder(
      builder: (context, box) {
        final fits = math.max(1, ((box.maxWidth + gap) / (cell + gap)).floor());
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
                      frameId: frameOf(players[j]),
                      cell: cell,
                      room: room,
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
  const _VoterFace({
    super.key,
    required this.player,
    required this.state,
    required this.frameId,
    required this.cell,
    required this.room,
  });

  final Player player;
  final FrameId frameId;
  final double cell;
  final double room;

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
        width: cell,
        child: Column(
          children: [
            Opacity(
              opacity: state == false ? 0.4 : 1,
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: room),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    PlayerAvatar(
                      name: player.username,
                      size: _face,
                      avatarId: AvatarCatalog.resolve(
                        player.avatarId,
                        seed: player.userId,
                      ),
                      frameId: frameId,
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
