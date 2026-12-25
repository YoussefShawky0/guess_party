import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/shared/design/feature_icon.dart';

/// One flat row of the Me page: drawn icon and label, with a thin line above
/// it. No box, no chevron. With [danger] it is the soft red log-out row, which
/// never has a line above it.
class ProfileRow extends StatelessWidget {
  const ProfileRow({
    super.key,
    required this.feature,
    required this.label,
    required this.onTap,
    this.danger = false,
    this.showDivider = true,
  });

  final GameFeature feature;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  /// The 1 px line above the row. Pass false on the first row of a list.
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    // Red that reads on both backgrounds: lighter on dark, deeper on light.
    final red = dark ? AppColors.imposterCardIcon : AppColors.errorDark;
    final fg = danger ? red : colors.textPrimary;
    final line = dark ? const Color(0xFF16304D) : const Color(0xFFD5DEEB);

    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: showDivider && !danger
              ? Border(top: BorderSide(color: line))
              : null,
        ),
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  FeatureIcon(feature, size: 31),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      label,
                      style: Theme.of(
                        context,
                      ).textTheme.labelLarge?.copyWith(fontSize: 17, color: fg),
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
