import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/shared/design/feature_icon.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// One line of a settings card: an optional drawn icon, the title, and at the
/// end a current [value] or a [trailing] widget such as a switch.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.title,
    this.icon,
    this.value,
    this.trailing,
    this.onTap,
  });

  final String title;
  final GameFeature? icon;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final feature = icon;
    final actionOnly = value == null && trailing == null;

    return MergeSemantics(
      child: Semantics(
        button: onTap != null,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: actionOnly ? 48 : 52),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: actionOnly ? 2 : 4,
                vertical: 6,
              ),
              child: Row(
                children: [
                  if (feature != null) ...[
                    FeatureIcon(feature, size: actionOnly ? 30 : 28),
                    SizedBox(width: actionOnly ? 14 : 12),
                  ],
                  Expanded(
                    child: Text(
                      title,
                      style: actionOnly
                          ? softText(
                              context,
                              size: 17,
                              weight: 600,
                              color: colors.textPrimary,
                            )
                          : textTheme.labelLarge?.copyWith(
                              fontSize: 16,
                              color: colors.textPrimary,
                            ),
                    ),
                  ),
                  if (value != null) ...[
                    const SizedBox(width: 12),
                    Expanded(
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
