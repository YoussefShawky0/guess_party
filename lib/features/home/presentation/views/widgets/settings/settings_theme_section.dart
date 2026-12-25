import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/theme/theme_cubit.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/settings_option.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/settings_tile_layout.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/theme_mini_screen.dart';
import 'package:guess_party/l10n/l10n.dart';

/// Dark, light, like phone: one tap applies in place. The chosen tile follows
/// the saved preference, so "like phone" stays chosen under either brightness.
class SettingsThemeSection extends StatelessWidget {
  const SettingsThemeSection({required this.themeCubit, super.key});

  final ThemeCubit themeCubit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final choices = <(ThemeMode, String, String)>[
      (ThemeMode.dark, l10n.dark, 'dark'),
      (ThemeMode.light, l10n.light, 'light'),
      (ThemeMode.system, l10n.systemDefault, 'system'),
    ];

    return SettingsOptionSection(
      title: l10n.theme,
      child: LayoutBuilder(
        builder: (context, box) {
          final tile = (box.maxWidth - 2 * kSettingsTileGap) / 3;
          final sideBySide = settingsLabelsFit(
            context,
            tile - SettingsOption.labelInset(pill: false),
            [
              for (final (_, label, _) in choices)
                (label, settingsOptionStyle(context)),
            ],
          );
          return BlocBuilder<ThemeCubit, ThemeMode>(
            bloc: themeCubit,
            builder: (context, saved) => SettingsTileRow(
              sideBySide: sideBySide,
              stackedGap: 8,
              children: [
                for (final (mode, label, name) in choices)
                  SettingsOption(
                    key: Key('settings-theme-$name'),
                    label: label,
                    selected: saved == mode,
                    stacked: !sideBySide,
                    preview: ThemeMiniScreen(mode),
                    onTap: () => themeCubit.setTheme(mode),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
