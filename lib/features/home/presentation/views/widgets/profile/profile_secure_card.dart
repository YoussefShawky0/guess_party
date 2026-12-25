import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/feature_icon.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// "Save your progress": shown to an account that can still be secured.
class ProfileSecureCard extends StatelessWidget {
  const ProfileSecureCard({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = GameTokens.of(context);
    final radius = BorderRadius.circular(20);

    return Semantics(
      button: true,
      label: '${l10n.profileSecureTitle}. ${l10n.profileSecureBody}',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: AppColors.stageInnocent,
        borderRadius: radius,
        child: InkWell(
          key: const Key('profile-secure'),
          borderRadius: radius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                children: [
                  const FeatureIcon(GameFeature.shield, size: 36),
                  SizedBox(width: tokens.spacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.profileSecureTitle,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                fontSize: 16,
                                height: 1.3,
                                color: Colors.white,
                              ),
                        ),
                        Text(
                          l10n.profileSecureBody,
                          style: softText(
                            context,
                            size: 13,
                            color: AppColors.successLight,
                          ),
                        ),
                      ],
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
