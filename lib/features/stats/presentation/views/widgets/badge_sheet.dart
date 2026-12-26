import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/stats/domain/badges.dart';
import 'package:guess_party/features/stats/presentation/badge_visuals.dart';
import 'package:guess_party/features/stats/presentation/views/widgets/badge_medal.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// A small sheet: the medal, its name, what it is for and the progress.
Future<void> showBadgeSheet(BuildContext context, BadgeProgress badge) {
  final colors = AppColors.of(context);
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: colors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _BadgeSheet(badge: badge),
  );
}

class _BadgeSheet extends StatelessWidget {
  const _BadgeSheet({required this.badge});

  final BadgeProgress badge;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);

    return SafeArea(
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
            child: Column(
              key: const Key('badge-sheet'),
              mainAxisSize: MainAxisSize.min,
              children: [
                BadgeMedal(badge: badge, size: 88),
                const SizedBox(height: 12),
                Text(
                  badge.id.localizedName(l10n),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontSize: 22,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  badge.id.localizedDescription(l10n),
                  textAlign: TextAlign.center,
                  style: softText(context, size: 15),
                ),
                if (badge.id.isOnlineOnly) ...[
                  const SizedBox(height: 4),
                  Text(
                    l10n.badgeOnlineOnlyNote,
                    key: const Key('badge-online-note'),
                    textAlign: TextAlign.center,
                    style: softText(context),
                  ),
                ],
                const SizedBox(height: 12),
                if (!badge.unlocked)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: LinearProgressIndicator(
                      value: badge.current / badge.target,
                      minHeight: 9,
                      color: AppColors.rewardGold,
                      backgroundColor: colors.background,
                    ),
                  ),
                if (!badge.unlocked) const SizedBox(height: 6),
                Text(badgeStatusText(context, badge), style: softText(context)),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: TextButton.styleFrom(minimumSize: const Size(88, 44)),
                  child: Text(
                    MaterialLocalizations.of(context).closeButtonLabel,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
