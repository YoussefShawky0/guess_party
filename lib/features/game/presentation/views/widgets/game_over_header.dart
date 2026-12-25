import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/cups/presentation/cup_text.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/l10n/l10n.dart';

import 'game_over_ranking.dart';

/// The headline of the results: a winner, a tie or "no winner". [hasWinner] is
/// false when nobody scored.
String gameOverHeadline(
  AppLocalizations l10n,
  List<RankedPlayer> standings, {
  required bool hasWinner,
}) {
  return switch (standings) {
    _ when !hasWinner => l10n.gameOverNoWinner,
    [_, final second, ...] when second.place == 1 => l10n.gameOverTie,
    [final first, ...] => l10n.gameOverWinner(isolate(first.player.username)),
    [] => l10n.gameOverNoWinner,
  };
}

/// "Game over" and the [headline] under it, at the top of the results.
class GameOverHeader extends StatelessWidget {
  const GameOverHeader({super.key, required this.headline});

  final String headline;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(24, 24, 24, 8),
      child: Column(
        children: [
          Text(
            l10n.gameOver,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: colors.textMuted),
          ),
          const SizedBox(height: 4),
          Semantics(
            header: true,
            child: Text(
              headline,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(color: colors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
