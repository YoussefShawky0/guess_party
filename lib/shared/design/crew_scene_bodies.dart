import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'crew_scene_art.dart';
import 'crew_scene_eyes.dart';
import 'crew_scene_frame.dart';

/// What the characters are doing right now.
class CrewMood {
  const CrewMood({
    required this.poseOf,
    required this.imposterPose,
    required this.hopper,
  });

  /// The poses for [act] (0 for none) and the taps: [shocked] crew show the
  /// shock face, a [duck] hides the imposter behind its card.
  factory CrewMood.of({
    required int act,
    required Set<CrewMember> shocked,
    required bool duck,
    required bool reduceMotion,
    required CrewMember? hopper,
  }) {
    return CrewMood(
      poseOf: (who) {
        if (shocked.contains(who)) return 'shock';
        final surprised = who == CrewMember.pear || who == CrewMember.round;
        return switch (act) {
          0 => 'calm',
          1 => 'look',
          _ => surprised ? 'shock' : 'look',
        };
      },
      // Without movement the card cannot rise, so a tap shows the panic face.
      imposterPose: duck
          ? (reduceMotion ? 'panic' : 'hide')
          : const ['calm', 'watched', 'panic', 'hide'][act],
      hopper: hopper,
    );
  }

  /// The pose name of a crew member: calm, look or shock.
  final String Function(CrewMember who) poseOf;
  final String imposterPose;

  /// The one that is hopping, if any.
  final CrewMember? hopper;
}

/// The five characters. With [eyesOnly] it draws just their eyes, in the same
/// pose and place, which the scene shows bright over its night layer; it takes
/// no taps.
class CrewBodies extends StatelessWidget {
  const CrewBodies({
    super.key,
    required this.frame,
    required this.mood,
    required this.hide,
    required this.hop,
    this.onTapCrew,
    this.onTapImposter,
    this.eyesOnly = false,
  });

  static const hopHeight = 14.0;

  final CrewFrame frame;
  final CrewMood mood;

  /// How far the imposter has ducked, and how far the hop has got: 0..1.
  final Animation<double> hide;
  final Animation<double> hop;
  final ValueChanged<CrewMember>? onTapCrew;
  final VoidCallback? onTapImposter;
  final bool eyesOnly;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([hide, hop]),
      builder: (_, _) => Stack(
        children: [
          for (final who in crewOrder)
            _character(
              key: Key('crew-${who.name}'),
              asset: 'assets/images/crew/${who.name}_${mood.poseOf(who)}.png',
              spot: crewSpots[who]!,
              lift: mood.hopper == who
                  ? -hopHeight * math.sin(math.pi * hop.value)
                  : 0,
              eyes: crewEyes[who]!,
              onTap: () => onTapCrew?.call(who),
            ),
          _character(
            key: const Key('crew-imposter'),
            asset: 'assets/images/crew/imposter_${mood.imposterPose}.png',
            spot: CrewSpot(
              imposterSpot.x,
              imposterSpot.y + imposterSink * hide.value,
              imposterSpot.scale,
              imposterSpot.tilt,
            ),
            eyes: imposterEyes,
            onTap: () => onTapImposter?.call(),
          ),
        ],
      ),
    );
  }

  Widget _character({
    required Key key,
    required String asset,
    required CrewSpot spot,
    required List<CrewEye> eyes,
    required VoidCallback onTap,
    double lift = 0,
  }) {
    Widget picture = Image.asset(
      asset,
      width: crewPictureWidth,
      height: crewPictureHeight,
      fit: BoxFit.fill,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
    if (eyesOnly) {
      picture = ClipPath(clipper: CrewEyeClipper(eyes), child: picture);
    } else {
      picture = GestureDetector(
        key: key,
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: picture,
      );
    }
    return Positioned(
      left: 0,
      top: 0,
      width: crewPictureWidth,
      height: crewPictureHeight,
      child: Transform(
        transform: frame.place(
          spot.x,
          spot.y + lift,
          spot.tilt,
          spot.scale,
          crewFeetX,
          crewFeetY,
        ),
        child: picture,
      ),
    );
  }
}

/// The word cards on the table. The imposter's rises when it ducks and tilts
/// while everyone stares at it.
class CrewCards extends StatelessWidget {
  const CrewCards({
    super.key,
    required this.frame,
    required this.hide,
    required this.tilt,
    required this.flip,
  });

  final CrewFrame frame;
  final Animation<double> hide;
  final Animation<double> tilt;

  /// The "?" is drawn the Arabic way round: mirror it for left to right.
  final bool flip;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([hide, tilt]),
      builder: (_, _) => Stack(
        children: [
          for (final who in crewOrder)
            _card(
              'card_word',
              crewCards[who]!.x,
              crewCards[who]!.y,
              crewCards[who]!.tilt,
            ),
          _card(
            'card_imposter',
            imposterCardSpot.x,
            imposterCardSpot.y - imposterCardRise * hide.value,
            imposterCardSpot.tilt + imposterStareTilt * tilt.value,
          ),
        ],
      ),
    );
  }

  Widget _card(String name, double x, double y, double degrees) {
    return Positioned(
      left: 0,
      top: 0,
      width: crewCardSize,
      height: crewCardSize,
      child: Transform(
        transform: frame.place(
          x,
          y,
          degrees,
          1,
          crewCardSize / 2,
          crewCardSize / 2,
        ),
        child: Transform.flip(
          flipX: flip,
          child: Image.asset(
            'assets/images/crew/$name.png',
            width: crewCardSize,
            height: crewCardSize,
            fit: BoxFit.fill,
            gaplessPlayback: true,
            filterQuality: FilterQuality.medium,
            excludeFromSemantics: true,
          ),
        ),
      ),
    );
  }
}
