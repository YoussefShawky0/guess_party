import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';

class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, this.title, required this.rows});

  final String? title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final title = this.title;
    final standalone = title == null;
    final light = Theme.of(context).brightness == Brightness.light;
    final line = Divider(
      height: 1,
      thickness: 1,
      color: standalone && light
          ? AppColors.settingsDividerLight
          : colors.textPrimary.withValues(alpha: standalone ? 0.04 : 0.1),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(2, 0, 2, 9),
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontSize: 17,
                  color: colors.textPrimary,
                ),
              ),
            ),
          ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: standalone && light ? Colors.white : colors.surface,
            borderRadius: BorderRadius.circular(standalone ? 20 : 18),
          ),
          child: Padding(
            padding: standalone
                ? const EdgeInsets.symmetric(horizontal: 14, vertical: 2)
                : const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            child: Column(
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0) line,
                  rows[i],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
