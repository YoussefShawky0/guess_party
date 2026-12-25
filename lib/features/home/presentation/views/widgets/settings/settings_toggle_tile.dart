import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/settings_tile_layout.dart';
import 'package:guess_party/shared/design/feature_icon.dart';

/// A big tile that is the whole switch: drawing, title and On/Off word.
/// Off is a quiet tile with the drawing greyed.
class SettingsToggleTile extends StatelessWidget {
  const SettingsToggleTile({
    required this.feature,
    required this.title,
    required this.stateLabel,
    required this.on,
    required this.onTap,
    super.key,
  });

  static const double _icon = 46;
  static const double _padding = 14;
  static const double _gap = 10;

  /// Width taken by everything except the text, for the fit measurement.
  static const double chrome = _padding * 2 + _icon + _gap;

  static const _grey = ColorFilter.matrix(<double>[
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0, 0, 0, 1, 0, //
  ]);

  final GameFeature feature;
  final String title;
  final String stateLabel;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final foreground = on ? tokens.primaryOn : colors.textPrimary;

    Widget drawing = FeatureIcon(feature, size: _icon);
    if (!on) {
      drawing = Opacity(
        opacity: 0.55,
        child: ColorFiltered(colorFilter: _grey, child: drawing),
      );
    }

    // One spoken label; the toggled state says on or off.
    return Semantics(
      button: true,
      toggled: on,
      label: title,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: on
            ? colors.surfaceLight
            : dark
            ? colors.surface
            : AppColors.settingsTileOffLight,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 80),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: _padding,
                vertical: 12,
              ),
              child: Row(
                children: [
                  drawing,
                  const SizedBox(width: _gap),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: settingsTileTitleStyle(
                            context,
                          ).copyWith(color: foreground),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          stateLabel,
                          style: settingsTileStateStyle(
                            context,
                          ).copyWith(color: foreground.withValues(alpha: 0.9)),
                        ),
                      ],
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
