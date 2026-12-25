import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';

/// A titled card of rows with thin lines between them.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, required this.title, required this.rows});

  final String title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final line = Divider(
      height: 1,
      thickness: 1,
      color: colors.textPrimary.withValues(alpha: 0.1),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
            color: colors.surface,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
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
