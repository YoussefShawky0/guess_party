import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/stats/domain/entities/player_stats.dart';
import 'package:guess_party/features/stats/presentation/views/stats_player.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/shared/design/page_header.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// The blue top of the stats page: title row, the player and the games and
/// rounds played. Same blue in both themes, also behind the status bar.
class StatsStage extends StatelessWidget {
  const StatsStage({
    super.key,
    required this.stats,
    required this.onBack,
    this.player,
    this.frameId = FrameId.plain,
  });

  final PlayerStats stats;
  final VoidCallback onBack;

  /// Replaces the gold ring of [player] and gets its own room around it.
  final FrameId frameId;

  /// Without it the stage shows only the title and the games line.
  final StatsPlayer? player;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final player = this.player;
    final line = Text(
      l10n.statsPlayedLine(
        l10n.statsGamesCount(stats.gamesPlayed),
        l10n.statsRoundsCount(stats.roundsPlayed),
      ),
      textAlign: player == null ? TextAlign.center : TextAlign.start,
      style: softText(context, size: 14, color: AppColors.textSecondary),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.stageTalk,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(34)),
        ),
        child: Padding(
          padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                children: [
                  // The stage is blue in both themes, so the title row uses
                  // the dark colours of the theme.
                  Theme(
                    data: theme.copyWith(
                      extensions: const [AppColorsTheme.dark, GameTokens.dark],
                    ),
                    child: PageHeader(
                      title: l10n.statsTitle,
                      buttonColor: AppColors.surface,
                      onBack: onBack,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      20,
                      6,
                      20,
                      20,
                    ),
                    child: player == null
                        ? line
                        : _PlayerRow(
                            player: player,
                            line: line,
                            frameId: frameId,
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PlayerRow extends StatelessWidget {
  const _PlayerRow({
    required this.player,
    required this.line,
    required this.frameId,
  });

  final StatsPlayer player;
  final Widget line;
  final FrameId frameId;

  static const double _size = 92;
  static const double _ring = 4;

  @override
  Widget build(BuildContext context) {
    final tokens = GameTokens.of(context);
    final avatarId = AvatarCatalog.isValid(player.avatarId)
        ? player.avatarId
        : (player.id == null ? null : AvatarCatalog.defaultFor(player.id!));

    return Row(
      children: [
        Padding(
          padding: EdgeInsets.all(
            PlayerAvatar.roomFor(_size - _ring * 2, frameId),
          ),
          child: Container(
            width: _size,
            height: _size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: frameId == FrameId.plain
                    ? tokens.reward.gold
                    : Colors.transparent,
                width: _ring,
              ),
            ),
            child: PlayerAvatar(
              name: player.name,
              size: _size - _ring * 2,
              avatarId: avatarId,
              frameId: frameId,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                player.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontSize: 30,
                  height: 1.25,
                  color: Colors.white,
                ),
              ),
              line,
            ],
          ),
        ),
      ],
    );
  }
}
