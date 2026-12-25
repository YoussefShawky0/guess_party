import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';

/// The card of action rows on the Settings page.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, required this.rows});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final light = Theme.of(context).brightness == Brightness.light;
    final line = Divider(
      height: 1,
      thickness: 1,
      color: light
          ? AppColors.settingsDividerLight
          : colors.textPrimary.withValues(alpha: 0.04),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: light ? Colors.white : colors.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++) ...[if (i > 0) line, rows[i]],
          ],
        ),
      ),
    );
  }
}
