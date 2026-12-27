import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/season/domain/entities/season_snapshot.dart';
import 'package:guess_party/features/season/presentation/season_art.dart';
import 'package:guess_party/features/season/presentation/season_palette.dart';
import 'package:guess_party/features/season/presentation/widgets/coin_amount.dart';
import 'package:guess_party/features/season/presentation/widgets/season_look.dart';
import 'package:guess_party/l10n/l10n.dart';

/// One thing for sale: its picture, its name and either "yours" or the price.
/// A price the player cannot pay yet is blue instead of gold; tapping it says
/// how many coins are missing, so the tile is never a dead end.
class SeasonItemTile extends StatelessWidget {
  const SeasonItemTile({
    super.key,
    required this.item,
    required this.coins,
    required this.onTap,
  });

  final SeasonItem item;
  final int coins;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final price = item.price!;
    final name = SeasonArt.itemName(l10n, item.id);
    final affordable = coins >= price;
    final radius = BorderRadius.circular(22);
    return Semantics(
      button: !item.owned,
      label: item.owned
          ? l10n.seasonItemOwned(name)
          : l10n.seasonItemForSale(name, price),
      excludeSemantics: true,
      onTap: item.owned ? null : onTap,
      child: Material(
        color: colors.surface,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: item.owned ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 14, 8, 13),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                SeasonLook(item: item, size: 104),
                Text(
                  name,
                  textAlign: TextAlign.center,
                  style: seasonText(
                    context,
                    size: 16.5,
                    weight: 700,
                    color: colors.textPrimary,
                  ),
                ),
                if (item.owned)
                  Padding(
                    padding: const EdgeInsets.all(4),
                    child: Text(
                      l10n.seasonOwned,
                      style: seasonText(
                        context,
                        size: 16,
                        weight: 800,
                        color: SeasonPalette.ownedText(context),
                      ),
                    ),
                  )
                else
                  _PriceChip(price: price, affordable: affordable),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PriceChip extends StatelessWidget {
  const _PriceChip({required this.price, required this.affordable});

  final int price;
  final bool affordable;

  @override
  Widget build(BuildContext context) {
    final face = affordable ? SeasonPalette.gold : SeasonPalette.blueChip;
    final edge = affordable
        ? SeasonPalette.goldEdge
        : SeasonPalette.blueChipEdge;
    return Container(
      key: Key('season-price-$price'),
      padding: const EdgeInsets.fromLTRB(9, 3, 13, 3),
      decoration: BoxDecoration(
        color: face,
        borderRadius: BorderRadius.circular(13),
        boxShadow: [BoxShadow(color: edge, offset: const Offset(0, 3))],
      ),
      child: CoinAmount(
        price,
        coinFirst: true,
        color: affordable ? SeasonPalette.navy : Colors.white,
      ),
    );
  }
}
