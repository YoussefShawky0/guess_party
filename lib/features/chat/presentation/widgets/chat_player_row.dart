import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:guess_party/shared/design/soft_text.dart';

class ChatPlayerRow extends StatelessWidget {
  const ChatPlayerRow({
    super.key,
    required this.players,
    required this.selectedId,
    required this.waitingIds,
    required this.onSelect,
  });

  final List<Player> players;
  final String? selectedId;
  final Set<String> waitingIds;
  final ValueChanged<Player>? onSelect;

  @override
  Widget build(BuildContext context) {
    final style = softText(
      context,
      size: 15,
      weight: 700,
      color: AppColors.textPrimary,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final widths = [
          for (final player in players)
            _seatWidth(context, player.username, style),
        ];
        return SingleChildScrollView(
          key: const Key('chat-player-row'),
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 5, 16, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: _spacing(widths, constraints.maxWidth),
            children: [
              for (final (index, player) in players.indexed)
                _Seat(
                  player: player,
                  width: widths[index],
                  style: style,
                  isSelected: player.id == selectedId,
                  dimmed: selectedId != null && player.id != selectedId,
                  waiting: waitingIds.contains(player.id),
                  onTap: onSelect == null ? null : () => onSelect!(player),
                ),
            ],
          ),
        );
      },
    );
  }

  double _seatWidth(BuildContext context, String name, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: name, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.localeOf(context),
    )..layout(maxWidth: 124);
    final width = painter.width.ceilToDouble().clamp(62.0, 124.0).toDouble();
    painter.dispose();
    return width;
  }

  double _spacing(List<double> widths, double viewport) {
    const preferred = 17.0;
    final seatWidth = widths.fold<double>(0, (sum, width) => sum + width);
    if (seatWidth + preferred * (widths.length - 1) + 32 <= viewport) {
      return preferred;
    }

    // Keep the next face visible even when the viewport would end in a gap.
    var leading = 16.0;
    var closest = double.infinity;
    var spacing = preferred;
    for (final (index, width) in widths.indexed) {
      if (index != 0) {
        final faceStart = leading + (width - 56) / 2;
        final min = (viewport - faceStart - 48) / index;
        final max = (viewport - faceStart - 8) / index;
        final candidate = preferred.clamp(min, max).toDouble();
        final change = (candidate - preferred).abs();
        if (candidate >= 8 && candidate <= 32 && change < closest) {
          spacing = candidate;
          closest = change;
        }
      }
      leading += width;
    }
    return spacing;
  }
}

class _Seat extends StatelessWidget {
  const _Seat({
    required this.player,
    required this.width,
    required this.style,
    required this.isSelected,
    required this.dimmed,
    required this.waiting,
    required this.onTap,
  });

  final Player player;
  final double width;
  final TextStyle style;
  final bool isSelected;
  final bool dimmed;
  final bool waiting;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: waiting
          ? '${player.username}, ${context.l10n.chatQuestionWaiting}'
          : player.username,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        key: ValueKey('chat-seat-${player.id}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Opacity(
          opacity: dimmed ? 0.5 : 1,
          child: SizedBox(
            width: width,
            child: Column(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    ChatRingedFace(
                      name: player.username,
                      player: player,
                      size: 56,
                      ring: isSelected
                          ? AppColors.rewardGold
                          : AppColors.talkSeatRing,
                    ),
                    if (waiting)
                      PositionedDirectional(
                        top: -4,
                        end: -6,
                        child: Container(
                          key: ValueKey('chat-waiting-${player.id}'),
                          width: 26,
                          height: 26,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: AppColors.rewardGold,
                            shape: BoxShape.circle,
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              context.l10n.chatQuestionMark,
                              style: softText(
                                context,
                                size: 14,
                                weight: 800,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 11),
                Text(
                  player.username,
                  textAlign: TextAlign.center,
                  style: style,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ChatRingedFace extends StatelessWidget {
  const ChatRingedFace({
    super.key,
    required this.name,
    required this.player,
    required this.size,
    required this.ring,
  });

  final String name;
  final Player? player;
  final double size;
  final Color ring;

  @override
  Widget build(BuildContext context) {
    // The ring says who is asked, so it stays; the face shrinks so that the
    // frame around it ends where the ring used to.
    final frame = player?.frameId ?? FrameId.plain;
    return SizedBox.square(
      dimension: size,
      child: Center(
        child: Container(
          foregroundDecoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: ring, width: 3),
          ),
          child: PlayerAvatar(
            name: name,
            size: PlayerAvatar.faceIn(size, frame),
            avatarId: player == null
                ? null
                : AvatarCatalog.resolve(player!.avatarId, seed: player!.userId),
            frameId: frame,
          ),
        ),
      ),
    );
  }
}
