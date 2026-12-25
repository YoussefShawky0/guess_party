import 'package:flutter/material.dart';
import 'package:guess_party/shared/widgets/notice_card.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/stats/domain/badges.dart';
import 'package:guess_party/features/stats/presentation/badge_visuals.dart';
import 'package:guess_party/features/stats/presentation/views/widgets/badge_feature.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/feature_icon.dart';

/// "New badge unlocked!" card shown on Game Over.
class NewBadgesCard extends StatelessWidget {
  final Set<BadgeId> badges;

  const NewBadgesCard({super.key, required this.badges});

  @override
  Widget build(BuildContext context) {
    final ordered = [
      for (final id in BadgeId.values)
        if (badges.contains(id)) id,
    ];
    return NoticeCard(
      key: const Key('new-badges-card'),
      borderColor: AppColors.goldMedal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          NoticeTitle(context.l10n.newBadgeUnlocked),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              for (final id in ordered)
                NoticeLine(
                  icon: FeatureIcon(id.feature, size: 24),
                  text: id.localizedName(context.l10n),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
