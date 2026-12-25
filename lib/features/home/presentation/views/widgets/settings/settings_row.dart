import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/shared/design/feature_icon.dart';

/// One line of a settings card: an optional drawn icon, the title, and at the
/// end a current [value] or a [trailing] widget such as a switch.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.title,
    this.icon,
    this.reserveIcon = false,
    this.value,
    this.trailing,
    this.onTap,
  });

  final String title;
  final GameFeature? icon;

  /// Keeps the empty icon space, so titles line up with rows that have one.
  final bool reserveIcon;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;

  static const double _iconSize = 28;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final feature = icon;

    return MergeSemantics(
      child: Semantics(
        button: onTap != null,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Row(
                children: [
                  if (feature != null)
                    FeatureIcon(feature, size: _iconSize)
                  else if (reserveIcon)
                    const SizedBox(width: _iconSize),
                  if (feature != null || reserveIcon) const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: textTheme.labelLarge?.copyWith(
                        fontSize: 16,
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                  if (value != null) ...[
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        value!,
                        textAlign: TextAlign.end,
                        style: textTheme.labelLarge?.copyWith(
                          fontSize: 15,
                          color: colors.textMuted,
                        ),
                      ),
                    ),
                  ],
                  if (trailing != null) ...[
                    const SizedBox(width: 12),
                    trailing!,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
