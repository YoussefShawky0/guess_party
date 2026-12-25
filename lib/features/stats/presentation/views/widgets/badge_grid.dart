import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/stats/domain/badges.dart';
import 'package:guess_party/features/stats/presentation/views/widgets/badge_medal.dart';
import 'package:guess_party/features/stats/presentation/views/widgets/badge_sheet.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// "Badges  2 of 6" and the medals in three columns. The rows are plain
/// `Expanded` cells, so big text only makes a row taller.
class BadgeGrid extends StatelessWidget {
  const BadgeGrid({super.key, required this.badges});

  final List<BadgeProgress> badges;

  static const _columns = 3;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final unlocked = badges.where((b) => b.unlocked).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 0, 2, 9),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n.badgesTitle,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontSize: 17,
                  color: AppColors.of(context).textPrimary,
                ),
              ),
              Text(
                l10n.badgeUnlockedCount(unlocked, badges.length),
                style: softText(context),
              ),
            ],
          ),
        ),
        for (var start = 0; start < badges.length; start += _columns) ...[
          if (start > 0) const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = start; i < start + _columns; i++)
                Expanded(
                  child: i < badges.length
                      ? Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: BadgeTile(
                            badge: badges[i],
                            onTap: () => showBadgeSheet(context, badges[i]),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
