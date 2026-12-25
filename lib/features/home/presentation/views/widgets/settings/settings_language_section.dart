import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/localization/locale_cubit.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/settings_option.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/settings_tile_layout.dart';
import 'package:guess_party/l10n/l10n.dart';

/// Arabic, English, like phone. A language is always named in its own
/// language, whatever the app is showing, so it can be found by anyone.
class SettingsLanguageSection extends StatelessWidget {
  const SettingsLanguageSection({required this.localeCubit, super.key});

  final LocaleCubit localeCubit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final choices = <(String?, String, String)>[
      ('ar', 'العربية', 'ar'),
      ('en', 'English', 'en'),
      (null, l10n.systemDefaultLanguage, 'system'),
    ];

    return SettingsOptionSection(
      title: l10n.language,
      // The pills carry their own 4 px of tap area above and below.
      titleGap: 4,
      child: LayoutBuilder(
        builder: (context, box) {
          final pill = (box.maxWidth - 2 * kSettingsTileGap) / 3;
          final sideBySide = settingsLabelsFit(
            context,
            pill - SettingsOption.labelInset(pill: true),
            [
              for (final (_, label, _) in choices)
                (label, settingsOptionStyle(context)),
            ],
          );
          return BlocBuilder<LocaleCubit, Locale?>(
            bloc: localeCubit,
            builder: (context, saved) => SettingsTileRow(
              sideBySide: sideBySide,
              stackedGap: 0,
              children: [
                for (final (code, label, name) in choices)
                  SettingsOption(
                    key: Key('settings-language-$name'),
                    label: label,
                    selected: saved?.languageCode == code,
                    onTap: () => localeCubit.setLocale(
                      code == null ? null : Locale(code),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
