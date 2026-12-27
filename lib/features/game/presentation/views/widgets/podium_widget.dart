import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/l10n/l10n.dart';

import 'game_over_control_slot.dart';
import 'game_over_player.dart';
import 'game_over_ranking.dart';
import 'podium_effects.dart';

class PodiumWidget extends StatefulWidget {
  const PodiumWidget({
    super.key,
    required this.standings,
    required this.currentUserId,
    required this.reserveFriendControl,
    this.friendControlBuilder,
    this.optionsBuilder,
  });

  /// At most three, already ranked. The first one has scored.
  final List<RankedPlayer> standings;
  final String? currentUserId;
  final bool reserveFriendControl;
  final Widget Function(Player player)? friendControlBuilder;

  /// The ⋮ of a player; null result for me. Online Mode only.
  final Widget? Function(Player player)? optionsBuilder;

  @override
  State<PodiumWidget> createState() => _PodiumWidgetState();
}

/// Second, first, third.
const _columns = [1, 0, 2];

class _PodiumWidgetState extends State<PodiumWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _entrance.value = 1;
    } else if (!_started) {
      _entrance.forward();
    }
    _started = true;
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final standings = widget.standings;
    if (standings.isEmpty) return const SizedBox.shrink();
    final tokens = GameTokens.of(context);
    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: PodiumRaysPainter(tokens.reward.gold, [
                for (final (column, index) in _columns.indexed)
                  if (index < standings.length && standings[index].place == 1)
                    Directionality.of(context) == TextDirection.ltr
                        ? column
                        : 2 - column,
              ]),
            ),
          ),
        ),
        if (!MediaQuery.disableAnimationsOf(context))
          Positioned.fill(
            child: ClipRect(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: PodiumConfettiPainter(_entrance, [
                    tokens.reward.gold,
                    AppColors.primaryLight,
                    AppColors.success,
                    AppColors.error,
                  ]),
                ),
              ),
            ),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final index in _columns) ...[
              if (index != 1) SizedBox(width: tokens.spacing.sm),
              Expanded(
                child: index >= standings.length
                    ? const SizedBox.shrink()
                    : _PodiumPlace(
                        entry: standings[index],
                        index: index,
                        entrance: _entrance,
                        isMe: _isMe(standings[index].player),
                        reserveFriendControl: widget.reserveFriendControl,
                        friendControl: widget.friendControlBuilder?.call(
                          standings[index].player,
                        ),
                        options: widget.optionsBuilder?.call(
                          standings[index].player,
                        ),
                        reserveOptions: widget.optionsBuilder != null,
                      ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  bool _isMe(Player player) =>
      widget.currentUserId != null && player.userId == widget.currentUserId;
}

class _PodiumPlace extends StatelessWidget {
  const _PodiumPlace({
    required this.entry,
    required this.index,
    required this.entrance,
    required this.isMe,
    required this.reserveFriendControl,
    required this.friendControl,
    required this.options,
    required this.reserveOptions,
  });

  final RankedPlayer entry;
  final int index;
  final Animation<double> entrance;
  final bool isMe;
  final bool reserveFriendControl;
  final Widget? friendControl;
  final Widget? options;
  final bool reserveOptions;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final winner = entry.place == 1;
    final avatarSize = winner ? 88.0 : 64.0;
    final (face, edge, ink) = switch (entry.place) {
      1 when winner => (
        tokens.reward.gold,
        tokens.reward.edge,
        AppColors.textDark,
      ),
      3 => (tokens.secondaryFace, tokens.secondaryEdge, tokens.secondaryOn),
      _ => (tokens.primaryFace, tokens.primaryEdge, tokens.primaryOn),
    };
    final blockHeight = switch (entry.place) {
      1 => 148.0,
      2 => 114.0,
      _ => 88.0,
    };
    final radius = BorderRadius.circular(tokens.radius.md);
    final riseStart = (2 - index) * .12;
    final rise = Interval(
      riseStart,
      riseStart + .25,
      curve: Curves.easeOutCubic,
    );
    final crownDrop = Interval(.49, .73, curve: tokens.motion.bounce);
    final nameStyle = textTheme.titleLarge!.copyWith(
      color: colors.textPrimary,
      fontSize: 14,
      height: 1.2,
    );

    return Semantics(
      container: true,
      explicitChildNodes: true,
      sortKey: OrdinalSortKey(index.toDouble()),
      child: Column(
        children: [
          Semantics(
            label: gameOverPlayerLabel(context, entry, isMe),
            excludeSemantics: true,
            child: Column(
              children: [
                Stack(
                  alignment: Alignment.topCenter,
                  clipBehavior: Clip.none,
                  children: [
                    Padding(
                      padding: EdgeInsetsDirectional.only(top: winner ? 16 : 0),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: GameOverAvatar(entry: entry, size: avatarSize),
                      ),
                    ),
                    // On the avatar, so it moves no name and no block.
                    if (isMe)
                      const Positioned(bottom: -6, child: GameOverYouTag()),
                    if (winner)
                      AnimatedBuilder(
                        animation: entrance,
                        child: Icon(
                          Icons.workspace_premium_rounded,
                          size: 30,
                          color: face,
                        ),
                        builder: (context, child) => Opacity(
                          opacity: const Interval(
                            .49,
                            .57,
                          ).transform(entrance.value),
                          child: Transform.translate(
                            offset: Offset(
                              0,
                              -18 * (1 - crownDrop.transform(entrance.value)),
                            ),
                            child: child,
                          ),
                        ),
                      ),
                  ],
                ),
                SizedBox(height: tokens.spacing.xs),
                // Reserve two lines so ties stay level with long and short names.
                SizedBox(
                  height: MediaQuery.textScalerOf(context).scale(14) * 1.2 * 2,
                  child: Center(
                    child: Text(
                      entry.player.username,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      strutStyle: StrutStyle.fromTextStyle(
                        nameStyle,
                        forceStrutHeight: true,
                      ),
                      style: nameStyle,
                    ),
                  ),
                ),
                SizedBox(height: tokens.spacing.xs),
                ClipRect(
                  child: AnimatedBuilder(
                    animation: entrance,
                    child: Container(
                      width: double.infinity,
                      height: blockHeight,
                      padding: EdgeInsetsDirectional.only(
                        bottom: tokens.button.depth,
                      ),
                      decoration: BoxDecoration(
                        color: edge,
                        borderRadius: radius,
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: face,
                          borderRadius: radius,
                        ),
                        child: Padding(
                          padding: EdgeInsets.all(tokens.spacing.sm),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${entry.place}',
                                  style: textTheme.headlineMedium?.copyWith(
                                    color: ink,
                                    fontSize: winner ? 48 : 38,
                                    height: 1,
                                  ),
                                ),
                                Text(
                                  context.l10n.scorePoints(entry.score),
                                  style: textTheme.titleLarge?.copyWith(
                                    color: ink,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    builder: (context, child) => Transform.translate(
                      offset: Offset(
                        0,
                        blockHeight * (1 - rise.transform(entrance.value)),
                      ),
                      child: child,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (reserveFriendControl)
            GameOverControlSlot(
              friend: friendControl,
              options: options,
              reserveOptions: reserveOptions,
            ),
        ],
      ),
    );
  }
}
