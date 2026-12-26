import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'crew_scene_art.dart';

/// How much of the title shows with the lamp out; a test keeps it readable.
const crewTitleNightOpacity = .55;
const crewTitleLoadingOpacity = .35;

/// The title: white, with an ink outline, one line that shrinks to fit.
class CrewSceneTitle extends StatelessWidget {
  const CrewSceneTitle(this.text, this.scale, {super.key});

  final String text;
  final double scale;

  @override
  Widget build(BuildContext context) {
    // A ring of sixteen shadows makes the outline in one Text.
    final reach = 4.5 * scale;
    final outline = [
      for (var i = 0; i < 16; i++)
        Shadow(
          color: CrewSceneColors.ink,
          offset: Offset.fromDirection(i * math.pi / 8, reach),
        ),
    ];
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 12 * scale),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text,
          maxLines: 1,
          // Fixed size: it is already a headline and must stay on the table.
          textScaler: TextScaler.noScaling,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: Colors.white,
            fontSize: math.max(24.0, 36 * scale),
            fontWeight: FontWeight.w800,
            height: 1,
            shadows: outline,
          ),
        ),
      ),
    );
  }
}
