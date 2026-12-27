import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/constants/game_constants.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/report/presentation/player_reporting.dart';
import 'package:guess_party/features/report/presentation/widgets/player_options_button.dart';
import 'package:guess_party/features/room/domain/entities/room.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/feature_icon.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:guess_party/shared/design/soft_text.dart';

FrameId _noFrame(Player player) => FrameId.plain;

class PlayersList extends StatelessWidget {
  const PlayersList({
    super.key,
    required this.room,
    required this.players,
    this.frameOf = _noFrame,
    this.onPlayerOptions,
    this.myUserId,
  });

  final Room room;
  final List<Player> players;

  /// Online Mode only: opens the ⋮ sheet of a seat. Null shows no ⋮. The
  /// callback is only given seats of someone else.
  final void Function(Player player)? onPlayerOptions;
  final String? myUserId;

  /// The frame around a player's face.
  final FrameId Function(Player player) frameOf;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final details = [
      if (room.category.isNotEmpty)
        l10n.categoryName(room.category, room.category),
      l10n.roundCount(room.maxRounds),
    ].join(l10n.waitingStageDetailSeparator);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: Text(
                l10n.waitingStageJoined(players.length),
                style: Theme.of(
                  context,
                ).textTheme.titleLarge!.copyWith(fontSize: 17),
              ),
            ),
            Expanded(
              child: Text(
                details,
                textAlign: TextAlign.end,
                style: softText(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 15),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = (constraints.maxWidth - 16) / 5;
            final size = math.min(54.0, width);
            // Between the face and the name, so a frame's bow or icicles stay
            // off the name. Every seat gets it, so the names stay in line.
            final below = players
                .map((player) => PlayerAvatar.roomFor(size, frameOf(player)))
                .fold(0.0, math.max);
            return Wrap(
              spacing: 4,
              runSpacing: 17,
              children: [
                for (var index = 0; index < room.maxPlayers; index++)
                  SizedBox(
                    width: width,
                    child: index < players.length
                        ? _withOptions(
                            players[index],
                            _OccupiedSeat(
                              player: players[index],
                              size: size,
                              frameId: frameOf(players[index]),
                              below: below,
                            ),
                          )
                        : _EmptySeat(
                            size: size,
                            needed: index < GameConstants.minPlayers,
                            lastNeeded:
                                players.length == GameConstants.minPlayers - 1,
                          ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  /// The ⋮ sits over the face, outside the seat's own label, so a screen
  /// reader finds both.
  Widget _withOptions(Player player, Widget seat) {
    final open = onPlayerOptions;
    if (open == null || !PlayerReporting.canOpen(player, myUserId: myUserId)) {
      return seat;
    }
    return Stack(
      alignment: Alignment.topCenter,
      children: [
        seat,
        PlayerOptionsButton(
          key: Key('seat-options-${player.id}'),
          name: player.username,
          onPressed: () => open(player),
        ),
      ],
    );
  }
}

class _OccupiedSeat extends StatelessWidget {
  const _OccupiedSeat({
    required this.player,
    required this.size,
    required this.frameId,
    required this.below,
  });

  final Player player;
  final double size;
  final FrameId frameId;

  /// Extra space between the face and the name.
  final double below;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final presence = player.isOnline ? l10n.online : l10n.offline;
    final label = [
      player.username,
      if (player.isHost) l10n.host,
      presence,
    ].join(', ');
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.topCenter,
              children: [
                PlayerAvatar(
                  name: player.username,
                  size: size,
                  avatarId: AvatarCatalog.resolve(
                    player.avatarId,
                    seed: player.userId,
                  ),
                  frameId: frameId,
                ),
                if (player.isHost)
                  const Positioned(
                    top: -15,
                    child: FeatureIcon(GameFeature.medal, size: 30),
                  ),
                if (!player.isOnline)
                  PositionedDirectional(
                    bottom: 0,
                    end: 0,
                    child: CircleAvatar(
                      radius: 9,
                      backgroundColor: AppColors.of(context).surface,
                      child: Icon(
                        Icons.cloud_off_rounded,
                        size: 12,
                        color: AppColors.of(context).textPrimary,
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: 3 + below),
            Text(
              player.username,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.titleLarge!.copyWith(fontSize: 15),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptySeat extends StatelessWidget {
  const _EmptySeat({
    required this.size,
    required this.needed,
    required this.lastNeeded,
  });

  final double size;
  final bool needed;
  final bool lastNeeded;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final colors = AppColors.of(context);
    final reward = GameTokens.of(context).reward;
    final gold = dark ? reward.gold : reward.edge;
    final caption = lastNeeded
        ? context.l10n.waitingStageOneNeeded
        : context.l10n.waitingStageSeatNeeded;
    return Column(
      children: [
        SizedBox.square(
          dimension: size,
          child: CustomPaint(
            painter: _SeatOutline(
              color: needed ? gold : AppColors.buttonPrimaryEdge,
              width: needed ? 3 : 2,
            ),
            child: needed
                ? Center(
                    child: ExcludeSemantics(
                      child: Text(
                        '?',
                        style: Theme.of(context).textTheme.headlineSmall!
                            .copyWith(
                              fontSize: 24,
                              height: 1,
                              color: dark ? gold : colors.textPrimary,
                            ),
                      ),
                    ),
                  )
                : null,
          ),
        ),
        if (needed)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(
              caption,
              textAlign: TextAlign.center,
              style: softText(context, color: dark ? gold : colors.textPrimary),
            ),
          ),
      ],
    );
  }
}

class _SeatOutline extends CustomPainter {
  const _SeatOutline({required this.color, required this.width});

  final Color color;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = (Offset.zero & size).deflate(width / 2);
    final paint = Paint()
      ..color = color
      ..strokeWidth = width
      ..style = PaintingStyle.stroke;
    const count = 24;
    const segment = 2 * math.pi / count;
    for (var index = 0; index < count; index++) {
      canvas.drawArc(bounds, index * segment, segment * .65, false, paint);
    }
  }

  @override
  bool shouldRepaint(_SeatOutline oldDelegate) =>
      color != oldDelegate.color || width != oldDelegate.width;
}
