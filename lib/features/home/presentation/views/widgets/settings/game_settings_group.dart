import 'package:flutter/material.dart';
import 'package:guess_party/core/localization/locale_cubit.dart';
import 'package:guess_party/core/services/game_feedback.dart';
import 'package:guess_party/core/theme/theme_cubit.dart';
import 'package:guess_party/features/game/presentation/feedback/game_feedback_listener.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/settings_language_section.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/settings_theme_section.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/settings_tile_layout.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/settings_toggle_tile.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/feature_icon.dart';

/// The game settings: sounds and vibration tiles (backed by [GameFeedback]),
/// then the theme and language choices, all applied in place.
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

  void _apply(Future<void> change) {
    setState(() {});
    change.whenComplete(() {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final service = _service;
    final sound = (
      title: l10n.soundEffects,
      on: l10n.settingsSoundOn,
      off: l10n.settingsSoundOff,
    );
    final vibration = (
      title: l10n.vibration,
      on: l10n.settingsVibrationOn,
      off: l10n.settingsVibrationOff,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, box) {
            final text =
                (box.maxWidth - kSettingsTileGap) / 2 -
                SettingsToggleTile.chrome;
            final title = settingsTileTitleStyle(context);
            final state = settingsTileStateStyle(context);
            final sideBySide = settingsLabelsFit(context, text, [
              for (final t in [sound, vibration]) ...[
                (t.title, title),
                (t.on, state),
                (t.off, state),
              ],
            ]);
            return SettingsTileRow(
              sideBySide: sideBySide,
              children: [
                SettingsToggleTile(
                  key: const Key('settings-sound'),
                  feature: GameFeature.sound,
                  title: sound.title,
                  stateLabel: service.soundEnabled ? sound.on : sound.off,
                  on: service.soundEnabled,
                  onTap: () =>
                      _apply(service.setSoundEnabled(!service.soundEnabled)),
                ),
                SettingsToggleTile(
                  key: const Key('settings-vibration'),
                  feature: GameFeature.vibration,
                  title: vibration.title,
                  stateLabel: service.hapticsEnabled
                      ? vibration.on
                      : vibration.off,
                  on: service.hapticsEnabled,
                  onTap: () => _apply(
                    service.setHapticsEnabled(!service.hapticsEnabled),
                  ),
                ),
              ],
            );
          },
        ),
        SettingsThemeSection(
          key: const Key('settings-theme'),
          themeCubit: widget.themeCubit,
        ),
        SettingsLanguageSection(
          key: const Key('settings-language'),
          localeCubit: widget.localeCubit,
        ),
      ],
    );
  }
}
