import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/localization/locale_cubit.dart';
import 'package:guess_party/core/theme/theme_cubit.dart';
import 'package:guess_party/l10n/l10n.dart';

Future<void> showLanguagePicker({
  required BuildContext context,
  required Locale? current,
  required LocaleCubit localeCubit,
}) {
  final options = <({Locale? locale, String label})>[
    (locale: null, label: context.l10n.systemDefaultLanguage),
    (locale: const Locale('en'), label: context.l10n.english),
    (locale: const Locale('ar'), label: context.l10n.arabic),
  ];

  return _showPicker<Locale?>(
    context: context,
    title: context.l10n.chooseLanguage,
    options: [
      for (final option in options)
        SettingsPickerOption(
          value: option.locale,
          label: option.label,
          selected:
              option.locale?.languageCode == current?.languageCode ||
              (option.locale == null && current == null),
        ),
    ],
    onSelected: localeCubit.setLocale,
  );
}

Future<void> showThemePicker({
  required BuildContext context,
  required ThemeMode current,
  required ThemeCubit themeCubit,
}) {
  return _showPicker<ThemeMode>(
    context: context,
    title: context.l10n.chooseTheme,
    options: [
      SettingsPickerOption(
        value: ThemeMode.dark,
        label: context.l10n.dark,
        selected: current == ThemeMode.dark,
      ),
      SettingsPickerOption(
        value: ThemeMode.light,
        label: context.l10n.light,
        selected: current == ThemeMode.light,
        badge: context.l10n.demo,
      ),
      SettingsPickerOption(
        value: ThemeMode.system,
        label: context.l10n.systemDefault,
        selected: current == ThemeMode.system,
      ),
    ],
    onSelected: themeCubit.setTheme,
  );
}

Future<void> _showPicker<T>({
  required BuildContext context,
  required String title,
  required List<SettingsPickerOption<T>> options,
  required ValueChanged<T> onSelected,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.of(context).surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => _SettingsPickerSheet<T>(
      title: title,
      options: options,
      onSelected: (value) {
        onSelected(value);
        Navigator.of(sheetContext).pop();
      },
    ),
  );
}

class SettingsPickerOption<T> {
  const SettingsPickerOption({
    required this.value,
    required this.label,
    required this.selected,
    this.badge,
  });

  final T value;
  final String label;
  final bool selected;
  final String? badge;
}

class _SettingsPickerSheet<T> extends StatelessWidget {
  const _SettingsPickerSheet({
    required this.title,
    required this.options,
    required this.onSelected,
  });

  final String title;
  final List<SettingsPickerOption<T>> options;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    title,
                    style: textTheme.titleLarge?.copyWith(
                      fontSize: 18,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                for (final option in options)
                  Semantics(
                    button: true,
                    selected: option.selected,
                    child: InkWell(
                      onTap: () => onSelected(option.value),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 52),
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: option.selected
                              ? AppColors.primary.withValues(alpha: 0.2)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: option.selected
                                ? AppColors.primary
                                : colors.cardBorder,
                          ),
                        ),
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                option.label,
                                style: textTheme.labelLarge?.copyWith(
                                  fontSize: 16,
                                  color: colors.textPrimary,
                                ),
                              ),
                            ),
                            if (option.badge case final badge?) ...[
                              const SizedBox(width: 8),
                              _PickerBadge(label: badge),
                            ],
                            const Spacer(),
                            if (option.selected)
                              Icon(
                                Icons.check_circle,
                                size: 20,
                                color: AppColors.primary,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PickerBadge extends StatelessWidget {
  const _PickerBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          fontSize: 12,
          color: AppColors.warning,
        ),
      ),
    );
  }
}
