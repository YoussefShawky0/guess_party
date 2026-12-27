import 'package:flutter/material.dart';
import 'package:guess_party/features/season/presentation/season_art.dart';
import 'package:guess_party/features/season/presentation/season_palette.dart';

/// A number of coins: the figure and the coin picture, always left to right,
/// also in Arabic. The balance of a page reads "166 coin"; a price on a tile
/// reads "coin 90", as in the approved drawings.
class CoinAmount extends StatelessWidget {
  const CoinAmount(
    this.amount, {
    super.key,
    required this.color,
    this.coin = 20,
    this.fontSize = 16,
    this.coinFirst = false,
  });

  final int amount;
  final Color color;
  final double coin;
  final double fontSize;
  final bool coinFirst;

  @override
  Widget build(BuildContext context) {
    final picture = ExcludeSemantics(
      child: Image.asset(
        SeasonArt.coin,
        width: coin,
        height: coin,
        filterQuality: FilterQuality.medium,
      ),
    );
    final figure = Text(
      '$amount',
      style: seasonText(context, size: fontSize, weight: 800, color: color),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      textDirection: TextDirection.ltr,
      spacing: coinFirst ? 5 : 6,
      children: coinFirst ? [picture, figure] : [figure, picture],
    );
  }
}
