import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// The gold used for "in use" and for progress: the bright one on dark cards,
/// the deeper one on light cards.
Color frameGold(BuildContext context) {
  final reward = GameTokens.of(context).reward;
  return Theme.of(context).brightness == Brightness.dark
      ? reward.gold
      : reward.edge;
}

/// One card of the Frames page: the player's own face wearing [frame], its
/// name and one caption line. A card with a [progress] shows how far the
/// player is. Without [onTap] it cannot be chosen.
class FrameTile extends StatelessWidget {
  const FrameTile({
    super.key,
    required this.frame,
    required this.playerName,
    required this.avatarId,
    required this.title,
    required this.caption,
    this.inUse = false,
    this.dimmed = false,
    this.spoken,
    this.progress,
    this.onTap,
  });

  final FrameId frame;
  final String playerName;
  final String avatarId;
  final String title;
  final String caption;
  final bool inUse;

  /// Locked or not yet available: the picture is faded.
  final bool dimmed;

  /// What a screen reader says after the title, when [caption] alone is not
  /// enough (a locked card says that it is locked).
  final String? spoken;

  /// 0 to 1, or null for no bar.
  final double? progress;
  final VoidCallback? onTap;

  static const double face = 48;
  static const double minHeight = 143;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final gold = frameGold(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(20);
    final fraction = progress;
    return Semantics(
      button: onTap != null,
      enabled: onTap != null,
      selected: inUse,
      label: '$title, ${spoken ?? caption}',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: colors.surface,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Ink(
            decoration: inUse
                ? BoxDecoration(
                    borderRadius: radius,
                    border: Border.all(color: gold, width: 3),
                  )
                : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: minHeight),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 22, 6, 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Opacity(
                      opacity: dimmed ? .5 : 1,
                      child: PlayerAvatar(
                        name: playerName,
                        size: face,
                        avatarId: avatarId,
                        frameId: frame,
                      ),
                    ),
                    const SizedBox(height: 19),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: softText(
                        context,
                        size: 15.5,
                        weight: 700,
                        color: colors.textPrimary,
                      ),
                    ),
                    Text(
                      caption,
                      textAlign: TextAlign.center,
                      style: softText(
                        context,
                        size: 13.5,
                        weight: inUse ? 700 : 400,
                        color: inUse && dark ? gold : colors.textSecondary,
                      ),
                    ),
                    if (fraction != null) ...[
                      const SizedBox(height: 5),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: FramesProgressBar(fraction: fraction),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The 7 px progress line, also used on the flame card.
class FramesProgressBar extends StatelessWidget {
  const FramesProgressBar({super.key, required this.fraction});

  final double fraction;

  @override
  Widget build(BuildContext context) {
    final track = AppColors.of(context).background;
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: SizedBox(
          height: 7,
          child: Stack(
            children: [
              Positioned.fill(child: ColoredBox(color: track)),
              Positioned.fill(
                child: FractionallySizedBox(
                  alignment: AlignmentDirectional.centerStart,
                  widthFactor: fraction.clamp(0.0, 1.0),
                  child: ColoredBox(color: frameGold(context)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
