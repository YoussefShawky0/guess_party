import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/feature_icon.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// Shown to a guest at the bottom of the stats: opens the upgrade page.
class StatsSecureCard extends StatelessWidget {
  const StatsSecureCard({super.key});

  void _open(BuildContext context) => context.push(AppRoutes.accountUpgrade);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final radius = BorderRadius.circular(18);

    return Semantics(
      button: true,
      label: '${l10n.secureYourAccount}. ${l10n.statsGuestCardTitle}',
      excludeSemantics: true,
      onTap: () => _open(context),
      child: Material(
        key: const Key('stats-guest-card'),
        color: colors.surface,
        borderRadius: radius,
        child: InkWell(
          key: const Key('stats-guest-upgrade'),
          borderRadius: radius,
          onTap: () => _open(context),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(
                children: [
                  const FeatureIcon(GameFeature.shield, size: 32),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.secureYourAccount,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                fontSize: 16,
                                color: colors.textPrimary,
                              ),
                        ),
                        Text(
                          l10n.statsGuestCardTitle,
                          style: softText(context),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    l10n.statsSecureAction,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontSize: 16,
                      color: colors.textMuted,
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
