import 'package:flutter/material.dart';

/// Height of the strip the crew shows in, in drawing units.
const double kCrewStrip = 92;

class _Peeker {
  const _Peeker(this.asset, this.centre, this.feet, this.height);

  final String asset;

  /// Centre from the middle of the row, in drawing units.
  final double centre;

  /// Feet below the top of the strip: below [kCrewStrip] means cut off.
  final double feet;
  final double height;
}

const _crew = [
  _Peeker('tall_look', -114, 118, 112),
  _Peeker('box_look', -57, 102, 101),
  _Peeker('imposter_calm', 3, 116, 114),
  _Peeker('pear_look', 63, 108, 104),
  _Peeker('round_look', 117, 108, 103),
];

/// The five of the crew peeking over the button. They are cut at the strip's
/// bottom edge, which is the top of the button, and [hide] slides them
/// straight down behind it (0 is up, 1 is gone).
class CrewRow extends StatelessWidget {
  const CrewRow({super.key, required this.unit, required this.hide});

  final double unit;
  final Animation<double> hide;

  @override
  Widget build(BuildContext context) {
    final height = kCrewStrip * unit;
    return ExcludeSemantics(
      child: ClipRect(
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: AnimatedBuilder(
            animation: hide,
            builder: (context, child) => Transform.translate(
              offset: Offset(0, hide.value * height),
              child: child,
            ),
            child: LayoutBuilder(
              builder: (context, box) => Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final peeker in _crew)
                    Positioned(
                      left:
                          box.maxWidth / 2 +
                          (peeker.centre - peeker.height * 0.395) * unit,
                      // The pictures end 9 of 570 pixels above their edge.
                      top:
                          (peeker.feet +
                              peeker.height * 0.016 -
                              peeker.height) *
                          unit,
                      width: peeker.height * 450 / 570 * unit,
                      height: peeker.height * unit,
                      child: Image.asset(
                        'assets/images/crew/${peeker.asset}.png',
                        fit: BoxFit.fill,
                        excludeFromSemantics: true,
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
