import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/stats/domain/badges.dart';
import 'package:guess_party/features/stats/presentation/badge_visuals.dart';
import 'package:guess_party/features/stats/presentation/views/widgets/badge_feature.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/feature_icon.dart';
import 'package:guess_party/shared/design/soft_text.dart';

const _grey = ColorFilter.matrix(<double>[
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0, 0, 0, 1, 0,
]);

/// "Yours" for an unlocked badge, "15 of 50" for a locked one.
String badgeStatusText(BuildContext context, BadgeProgress badge) =>
    badge.unlocked
    ? context.l10n.badgeYours
    : context.l10n.badgeProgress(badge.current, badge.target);

/// The round medal. Unlocked: gold with a darker bottom edge. Locked: dark,
/// grey and dimmed, so the state also shows without colour vision.
class BadgeMedal extends StatelessWidget {
  const BadgeMedal({super.key, required this.badge, this.size = 74});

  final BadgeProgress badge;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = GameTokens.of(context);
    final unlocked = badge.unlocked;
    const edge = 5.0;
    final icon = FeatureIcon(badge.id.feature, size: size * 0.45);

    Widget disc(Color color) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: icon,
    );

    if (!unlocked) {
      return ColorFiltered(
        colorFilter: _grey,
        child: Opacity(
          opacity: 0.65,
          child: Padding(
            padding: const EdgeInsets.only(bottom: edge),
            child: disc(AppColors.of(context).surface),
          ),
        ),
      );
    }
    return SizedBox(
      width: size,
      height: size + edge,
      child: Stack(
        children: [
          PositionedDirectional(
            top: edge,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: tokens.reward.edge,
                shape: BoxShape.circle,
              ),
            ),
          ),
          PositionedDirectional(top: 0, child: disc(tokens.reward.gold)),
        ],
      ),
    );
  }
}

/// One medal with its name and status under it. A tap says what it is for.
class BadgeTile extends StatelessWidget {
  const BadgeTile({super.key, required this.badge, required this.onTap});

  final BadgeProgress badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = badgeStatusText(context, badge);
    final name = badge.id.localizedName(l10n);
    final label = [
      name,
      badge.id.localizedDescription(l10n),
      badge.unlocked ? l10n.badgeUnlockedSemantics : l10n.badgeLockedSemantics,
      status,
    ].join('. ');

    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        key: Key('badge-${badge.id.name}'),
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Column(
          children: [
            BadgeMedal(badge: badge),
            const SizedBox(height: 6),
            Text(
              name,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontSize: 14,
                color: AppColors.of(context).textPrimary,
              ),
            ),
            Text(status, textAlign: TextAlign.center, style: softText(context)),
          ],
        ),
      ),
    );
  }
}
