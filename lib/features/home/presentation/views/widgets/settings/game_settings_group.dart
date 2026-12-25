import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/localization/locale_cubit.dart';
import 'package:guess_party/core/services/game_feedback.dart';
import 'package:guess_party/core/theme/theme_cubit.dart';
import 'package:guess_party/features/game/presentation/feedback/game_feedback_listener.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/settings_group.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/settings_picker_sheets.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/settings_row.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/feature_icon.dart';

/// The "Game" card: sounds and vibration (switches backed by [GameFeedback]),
/// theme and language with their current value at the end.
class GameSettingsGroup extends StatefulWidget {
  const GameSettingsGroup({
    required this.themeCubit,
    required this.localeCubit,
    super.key,
  });

  final ThemeCubit themeCubit;
  final LocaleCubit localeCubit;

  @override
  State<GameSettingsGroup> createState() => _GameSettingsGroupState();
}

class _GameSettingsGroupState extends State<GameSettingsGroup> {
  GameFeedback? _feedback;

  GameFeedback get _service => _feedback ??= gameFeedbackOf(context);

  void _setSound(bool value) => _apply(_service.setSoundEnabled(value));

  void _setHaptics(bool value) => _apply(_service.setHapticsEnabled(value));

  void _apply(Future<void> change) {
    setState(() {});
    change.whenComplete(() {
      if (mounted) setState(() {});
    });
  }

  Widget _switch(Key key, bool value, ValueChanged<bool> onChanged) {
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    return Switch(
      key: key,
      value: value,
      onChanged: onChanged,
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? tokens.primaryFace
            : Color.alphaBlend(
                colors.textPrimary.withValues(alpha: 0.25),
                colors.surface,
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final service = _service;

    return SettingsGroup(
      title: l10n.game,
      rows: [
        SettingsRow(
          key: const Key('settings-sound'),
          title: l10n.soundEffects,
          icon: GameFeature.sound,
          onTap: () => _setSound(!service.soundEnabled),
          trailing: _switch(
            const Key('settings-sound-switch'),
            service.soundEnabled,
            _setSound,
          ),
        ),
        SettingsRow(
          key: const Key('settings-vibration'),
          title: l10n.vibration,
          icon: GameFeature.vibration,
          onTap: () => _setHaptics(!service.hapticsEnabled),
          trailing: _switch(
            const Key('settings-vibration-switch'),
            service.hapticsEnabled,
            _setHaptics,
          ),
        ),
        BlocBuilder<ThemeCubit, ThemeMode>(
          bloc: widget.themeCubit,
          builder: (context, mode) => SettingsRow(
            key: const Key('settings-theme'),
            title: l10n.theme,
            icon: GameFeature.moon,
            value: switch (mode) {
              ThemeMode.dark => l10n.dark,
              ThemeMode.light => l10n.light,
              ThemeMode.system => l10n.systemDefault,
            },
            onTap: () => showThemePicker(
              context: context,
              current: mode,
              themeCubit: widget.themeCubit,
            ),
          ),
        ),
        BlocBuilder<LocaleCubit, Locale?>(
          bloc: widget.localeCubit,
          builder: (context, locale) => SettingsRow(
            key: const Key('settings-language'),
            title: l10n.language,
            icon: GameFeature.globe,
            value: switch (locale?.languageCode) {
              'en' => l10n.english,
              'ar' => l10n.arabic,
              _ => l10n.systemDefaultLanguage,
            },
            onTap: () => showLanguagePicker(
              context: context,
              current: locale,
              localeCubit: widget.localeCubit,
            ),
          ),
        ),
      ],
    );
  }
}
