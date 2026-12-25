import 'package:flutter/material.dart';
import 'package:guess_party/shared/design/crew_scene_art.dart';
import 'package:guess_party/shared/design/feature_icon.dart';
import 'package:guess_party/shared/design/press_area.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// The round settings button in the top corner: a 44 px disc inside a 48 px
/// tap area.
class HomeSettingsChip extends StatelessWidget {
  const HomeSettingsChip({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: PressArea(
          onTap: onTap,
          focusColor: CrewSceneColors.onGlass,
          focusRadius: 24,
          builder: (_, pressed) => PressScale(
            pressed: pressed,
            child: const SizedBox.square(
              dimension: 48,
              child: Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: CrewSceneColors.chip,
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox.square(
                    dimension: 44,
                    child: Center(
                      child: FeatureIcon(GameFeature.settings, size: 28),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The small "how to play" text link under the title, with a 48 px tap area
/// and no box.
class HomeHowToLink extends StatelessWidget {
  const HomeHowToLink({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: PressArea(
        onTap: onTap,
        focusColor: CrewSceneColors.onGlass,
        focusRadius: 12,
        builder: (context, pressed) => ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: PressScale(
            pressed: pressed,
            scale: .96,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: softText(
                    context,
                    size: 15,
                    weight: 600,
                    color: CrewSceneColors.onGlassMuted,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
