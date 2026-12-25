import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/feature_icon.dart';

/// "Save your progress": shown to an account that can still be secured.
class ProfileSecureCard extends StatelessWidget {
  const ProfileSecureCard({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = GameTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(tokens.radius.md);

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
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: EdgeInsets.all(tokens.spacing.lg),
              child: Row(
                children: [
                  const FeatureIcon(GameFeature.shield, size: 40),
                  SizedBox(width: tokens.spacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.profileSecureTitle,
                          style: textTheme.titleLarge?.copyWith(
                            fontSize: 18,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          l10n.profileSecureBody,
                          style: textTheme.labelLarge?.copyWith(
                            fontSize: 14,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: Colors.white),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
