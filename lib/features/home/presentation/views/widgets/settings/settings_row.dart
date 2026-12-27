import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/shared/design/feature_icon.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// One line of the settings card: a drawn icon and what it opens. With
/// [switchValue] it is a switch: tapping anywhere on the row calls [onTap].
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.title,
    required this.icon,
    required this.onTap,
    this.subtitle,
    this.switchValue,
  });

  final String title;
  final GameFeature icon;
  final VoidCallback onTap;
  final String? subtitle;
  final bool? switchValue;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final subtitle = this.subtitle;
    final switchValue = this.switchValue;
    return MergeSemantics(
      child: Semantics(
        button: true,
        toggled: switchValue,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
              child: Row(
                children: [
                  FeatureIcon(icon, size: 30),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: softText(
                            context,
                            size: 17,
                            weight: 600,
                            color: colors.textPrimary,
                          ),
                        ),
                        if (subtitle != null)
                          Text(
                            subtitle,
                            style: softText(
                              context,
                              size: 14,
                              color: colors.textPrimary.withValues(alpha: 0.7),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (switchValue != null)
                    // The row handles the tap; the switch only shows the state.
                    ExcludeSemantics(
                      child: IgnorePointer(
                        child: Switch(value: switchValue, onChanged: (_) {}),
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
