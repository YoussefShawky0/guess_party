import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/stats/domain/entities/player_stats.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// The three numbers that matter, with thin lines between them, and the
/// rounds as impostor in a small line under them.
class StatsNumbers extends StatelessWidget {
  const StatsNumbers({super.key, required this.stats});

  final PlayerStats stats;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final cells = [
      (stats.gamesWon, l10n.statsWins),
      (stats.correctVotes, l10n.statsCorrectVotes),
      (stats.imposterEscapes, l10n.statsEscapes),
    ];

    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < cells.length; i++)
                Expanded(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: i == 0
                          ? null
                          : BorderDirectional(
                              start: BorderSide(color: colors.cardBorder),
                            ),
                    ),
                    child: MergeSemantics(
                      child: Column(
                        children: [
                          Text(
                            '${cells[i].$1}',
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  fontSize: 34,
                                  height: 1.1,
                                  color: colors.textPrimary,
                                ),
                          ),
                          Text(
                            cells[i].$2,
                            textAlign: TextAlign.center,
                            style: softText(context),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          l10n.statsImposterLine(l10n.statsRoundsCount(stats.roundsAsImposter)),
          key: const Key('stats-imposter-line'),
          textAlign: TextAlign.center,
          style: softText(context),
        ),
      ],
    );
  }
}
