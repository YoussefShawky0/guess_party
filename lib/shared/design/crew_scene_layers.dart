import 'package:flutter/material.dart';

import 'crew_lamp_button.dart';
import 'crew_scene_art.dart';
import 'crew_scene_bodies.dart';
import 'crew_scene_frame.dart';
import 'crew_scene_lamp.dart';
import 'crew_scene_lamp_painters.dart';
import 'crew_scene_title.dart';

/// The bottom of the scene: the dark blue of the table runs on under [child]
/// and goes dark with the rest of the picture when the lamp is out.
class CrewSceneFooter extends StatelessWidget {
  const CrewSceneFooter({super.key, required this.lamp, required this.child});

  final CrewLamp lamp;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: CrewSceneColors.table)),
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(painter: CrewShadePainter(lamp: lamp)),
          ),
        ),
        child,
      ],
    );
  }
}

/// All the layers of the picture, from the sky to the lamp button, for one
/// [frame]. Only the corner widgets and the lamp button are outside the one
/// label a screen reader gets, the title.
class CrewSceneLayers extends StatelessWidget {
  const CrewSceneLayers({
    super.key,
    required this.frame,
    required this.lamp,
    required this.title,
    required this.mood,
    required this.hide,
    required this.hop,
    required this.tilt,
    required this.onTapCrew,
    required this.onTapImposter,
    required this.onToggleLamp,
    this.trailing,
  });

  final CrewFrame frame;
  final CrewLamp lamp;
  final String title;
  final CrewMood mood;
  final Animation<double> hide;
  final Animation<double> hop;
  final Animation<double> tilt;
  final ValueChanged<CrewMember>? onTapCrew;
  final VoidCallback? onTapImposter;
  final VoidCallback? onToggleLamp;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final flip = Directionality.of(context) == TextDirection.ltr;
    final toggle = onToggleLamp;
    return Stack(
      children: [
        Positioned.fill(
          // The crew may be taller than a short scene: clip them at its top.
          child: ClipRect(
            child: Semantics(
              container: true,
              label: title,
              excludeSemantics: true,
              child: Stack(
                children: [
                  const Positioned.fill(
                    child: ColoredBox(color: CrewSceneColors.sky),
                  ),
                  Positioned.fill(
                    child: CustomPaint(
                      painter: CrewConePainter(lamp: lamp, frame: frame),
                    ),
                  ),
                  Positioned.fill(
                    child: CrewBodies(
                      frame: frame,
                      mood: mood,
                      hide: hide,
                      hop: hop,
                      onTapCrew: onTapCrew,
                      onTapImposter: onTapImposter,
                    ),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(painter: CrewTablePainter(frame)),
                    ),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CrewCards(
                        frame: frame,
                        hide: hide,
                        tilt: tilt,
                        flip: flip,
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(painter: CrewShadePainter(lamp: lamp)),
                    ),
                  ),
                  // Over the night layer: the lamp, and only the eyes.
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: CrewLampPainter(lamp: lamp, frame: frame),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: FadeTransition(
                        opacity: lamp.nightAnimation,
                        child: CrewBodies(
                          frame: frame,
                          mood: mood,
                          hide: hide,
                          hop: hop,
                          eyesOnly: true,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    // The screen's edges, not the scene's: the scene may be
                    // wider than the screen, and the title must not be cut.
                    left: 12,
                    right: 12,
                    top: frame.top + 316 * frame.scale,
                    child: IgnorePointer(
                      child: FadeTransition(
                        opacity: Tween(
                          begin: 1.0,
                          end: lamp.hasStartupShade
                              ? crewTitleLoadingOpacity
                              : crewTitleNightOpacity,
                        ).animate(lamp.nightAnimation),
                        child: CrewSceneTitle(title, frame.scale),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (toggle != null)
          CrewLampButton(frame: frame, isOn: lamp.isOn, onToggle: toggle),
        if (trailing != null)
          PositionedDirectional(
            top: frame.topInset + 8,
            end: 12,
            child: trailing!,
          ),
      ],
    );
  }
}
