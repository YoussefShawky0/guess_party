import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// A long name may get this much smaller at normal text size before it ends
/// in an ellipsis.
const double _smallestShare = 0.85;

TextStyle _nameStyle(BuildContext context, double size) =>
    softText(context, size: size, weight: 800, color: AppColors.textDark);

/// Height a card needs for one line of its name at the real text scale.
double nameCardHeight(BuildContext context, {required double unit}) {
  final line = MediaQuery.textScalerOf(context).scale(16 * unit) * 1.4;
  // 4 units of border and padding on each side.
  return line + 8 * unit;
}

/// A white name card on the table. A name that does not fit gets smaller, but
/// never below the size it would have at normal text, which is also as small
/// as a long name goes before it ends in an ellipsis. Screen readers get the
/// full name from the semantics node around the card.
class NameCard extends StatelessWidget {
  const NameCard({
    super.key,
    required this.name,
    required this.size,
    required this.unit,
  });

  final String name;
  final Size size;

  /// Pixels per drawing unit of this card.
  final double unit;

  double _widthAt(BuildContext context, double fontSize) {
    final painter = TextPainter(
      text: TextSpan(
        text: name,
        // What the Text will really draw: the inherited style adds spacing.
        style: DefaultTextStyle.of(
          context,
        ).style.merge(_nameStyle(context, fontSize)),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  /// The font size, before text scaling, that fits [room] if any does.
  double _fit(BuildContext context, double room) {
    final base = 16 * unit;
    final grow = MediaQuery.textScalerOf(context).scale(base) / base;
    final floor = _smallestShare / (grow < 1 ? 1 : grow);
    var share = 1.0;
    // Width is close to linear in the size; a few steps absorb the rest.
    for (var i = 0; i < 4; i++) {
      final width = _widthAt(context, base * share);
      if (width <= room || share <= floor) break;
      share = (share * room / width * 0.98).clamp(floor, 1.0);
    }
    return base * share;
  }

  @override
  Widget build(BuildContext context) {
    final border = 3 * unit;
    final room = size.width - 2 * (border + 3 * unit);
    return Container(
      width: size.width,
      height: size.height,
      alignment: Alignment.center,
      padding: EdgeInsets.symmetric(horizontal: 3 * unit),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(9 * unit),
        border: Border.all(color: AppColors.sceneInk, width: border),
      ),
      child: Text(
        name,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: _nameStyle(context, _fit(context, room)),
      ),
    );
  }
}
