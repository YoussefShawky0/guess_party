import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/stats/domain/badge_summary.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// Games played, wins and badges unlocked: three equal boxes.
class ProfileMiniStats extends StatelessWidget {
  const ProfileMiniStats({super.key, required this.summary});

  final BadgeSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    const gap = SizedBox(width: 10);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _Box(
              value: '${summary.gamesPlayed}',
              label: l10n.profileGames,
            ),
          ),
          gap,
          Expanded(
            child: _Box(value: '${summary.gamesWon}', label: l10n.profileWins),
          ),
          gap,
          Expanded(
            child: _Box(
              value: '${summary.unlocked}/${summary.total}',
              label: l10n.profileBadges,
              semanticLabel: l10n.badgeCountSemantics(
                summary.unlocked,
                summary.total,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({required this.value, required this.label, this.semanticLabel});

  final String value;
  final String label;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      container: true,
      label: semanticLabel ?? '$label: $value',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(tokens.radius.md),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // "3/9" keeps its order in Arabic too, like the trophy chip.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                textDirection: TextDirection.ltr,
                style: textTheme.headlineSmall?.copyWith(
                  color: colors.textPrimary,
                  fontSize: 23,
                  height: 1.2,
                ),
              ),
            ),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: softText(context, size: 13, color: colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
