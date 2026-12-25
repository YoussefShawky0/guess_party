import 'package:flutter/material.dart';

class JoinRoomHeader extends StatelessWidget {
  const JoinRoomHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 108,
      child: ClipRect(
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            for (final (asset, x, top, width) in const [
              ('pear_look', -72.0, -6.0, 97.0),
              ('imposter_watched', 0.0, 17.0, 85.0),
              ('tall_look', 78.0, 8.0, 85.0),
            ])
              Positioned(
                top: top,
                child: Transform.translate(
                  offset: Offset(x, 0),
                  child: Image.asset(
                    'assets/images/crew/$asset.png',
                    width: width,
                    height: width * 570 / 450,
                    excludeFromSemantics: true,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
