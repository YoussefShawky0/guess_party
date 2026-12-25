import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/soft_text.dart';

import 'settings_text_width.dart';

class SettingsFooter extends StatelessWidget {
  const SettingsFooter({
    super.key,
    required this.version,
    required this.onDelete,
    required this.onDeveloper,
  });

  final String version;
  final VoidCallback onDelete;
  final VoidCallback onDeveloper;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final versionLabel = '${l10n.appVersion} $version';
    final versionStyle = softText(context, size: 12);
    final deleteStyle = Theme.of(context).textTheme.labelLarge!.copyWith(
      fontSize: 15,
      color: dark ? AppColors.imposterCardIcon : AppColors.settingsDangerLight,
    );
    final versionText = Text(versionLabel, style: versionStyle);
    final delete = TextButton(
      key: const Key('settings-delete-account'),
      onPressed: onDelete,
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        textStyle: deleteStyle,
      ),
      child: Text(l10n.deleteAccount, style: deleteStyle),
    );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 4),
          child: LayoutBuilder(
            builder: (context, constraints) {
              const gap = 8.0;
              final width =
                  settingsTextWidth(context, versionLabel, versionStyle) +
                  gap +
                  math.max(
                    48,
                    8 +
                        settingsTextWidth(
                          context,
                          l10n.deleteAccount,
                          deleteStyle,
                        ),
                  );
              if (width <= constraints.maxWidth) {
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [versionText, delete],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  versionText,
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: delete,
                  ),
                ],
              );
            },
          ),
        ),
        TextButton(
          key: const Key('settings-developer'),
          onPressed: onDeveloper,
          style: TextButton.styleFrom(minimumSize: const Size(88, 48)),
          child: Text(
            '${l10n.developer}: Youssef Shawky',
            textAlign: TextAlign.center,
            style: softText(context),
          ),
        ),
      ],
    );
  }
}
