import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/shared/design/feature_icon.dart';

/// One row of the Me page: drawn icon, label and a chevron that mirrors.
/// With [danger] it is the red log-out row.
class ProfileRow extends StatelessWidget {
  const ProfileRow({
    super.key,
    required this.feature,
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  final GameFeature feature;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    // Red that reads on both backgrounds: lighter on dark, deeper on light.
    final red = dark ? AppColors.imposterCardIcon : AppColors.errorDark;
    final fg = danger ? red : colors.textPrimary;
    final radius = BorderRadius.circular(tokens.radius.md);

    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: danger ? Colors.transparent : colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: danger ? red : colors.cardBorder),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: tokens.spacing.lg,
                vertical: tokens.spacing.sm,
              ),
              child: Row(
                children: [
                  FeatureIcon(feature, size: 31),
                  SizedBox(width: tokens.spacing.md),
                  Expanded(
                    child: Text(
                      label,
                      style: Theme.of(
                        context,
                      ).textTheme.labelLarge?.copyWith(fontSize: 17, color: fg),
                    ),
                  ),
                  if (!danger) Icon(Icons.chevron_right, color: fg),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
