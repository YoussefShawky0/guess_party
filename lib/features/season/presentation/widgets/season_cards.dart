import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/season/domain/entities/season_snapshot.dart';
import 'package:guess_party/features/season/presentation/season_art.dart';
import 'package:guess_party/features/season/presentation/season_palette.dart';
import 'package:guess_party/features/season/presentation/widgets/season_look.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

const _plum = Color(0xFF4C2A86);
const _plumDark = Color(0xFF2D1757);
const _plumText = Color(0xFFE4DBFA);

/// The legendary: shown full colour, never sold. One bar for each thing to buy
/// shows how far the set is; the legendary also needs the whole road.
class LegendaryCard extends StatelessWidget {
  const LegendaryCard({super.key, required this.item, required this.season});

  final SeasonItem item;
  final Season season;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sold = season.itemsForSale.toList();
    final owned = sold.where((it) => it.owned).length;
    final name = SeasonArt.itemName(l10n, item.id);
    return Semantics(
      label:
          '$name, ${item.owned ? l10n.seasonOwned : l10n.seasonLegendaryHint}',
      excludeSemantics: true,
      child: Container(
        key: const Key('season-legendary'),
        margin: const EdgeInsets.symmetric(vertical: 16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: _plum,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: SeasonPalette.gold, width: 2.5),
        ),
        child: Row(
          spacing: 14,
          children: [
            DecoratedBox(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: SeasonPalette.gold, spreadRadius: 3),
                ],
              ),
              child: SeasonLook(item: item, size: 92),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: seasonText(
                      context,
                      size: 19,
                      weight: 800,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    item.owned ? l10n.seasonOwned : l10n.seasonLegendaryHint,
                    style: seasonText(
                      context,
                      size: 14,
                      weight: item.owned ? 800 : 400,
                      color: item.owned ? SeasonPalette.gold : _plumText,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Row(
                    spacing: 6,
                    children: [
                      for (var i = 0; i < sold.length; i++)
                        Flexible(
                          child: Container(
                            constraints: const BoxConstraints(maxWidth: 44),
                            height: 8,
                            decoration: BoxDecoration(
                              color: i < owned ? SeasonPalette.gold : _plumDark,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The Royal frame, a gift of the road: the player's own face wearing it.
class RoyalGift extends StatelessWidget {
  const RoyalGift({
    super.key,
    required this.userId,
    required this.name,
    required this.avatarId,
  });

  final String userId;
  final String name;
  final String? avatarId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    return Semantics(
      label: '${l10n.seasonFrameRoyal}, ${l10n.seasonRoyalNote}',
      excludeSemantics: true,
      child: Container(
        key: const Key('season-royal-gift'),
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          spacing: 14,
          children: [
            SizedBox.square(
              dimension: 62,
              child: Center(
                child: PlayerAvatar(
                  name: name,
                  size: 44,
                  avatarId: AvatarCatalog.resolve(avatarId, seed: userId),
                  frameId: FrameId.royal,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.seasonFrameRoyal,
                    style: seasonText(
                      context,
                      size: 16.5,
                      weight: 800,
                      color: colors.textPrimary,
                    ),
                  ),
                  Text(
                    l10n.seasonRoyalNote,
                    style: seasonText(
                      context,
                      size: 14,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Get the whole set". Real payments do not exist yet, so it says "soon"
/// where the price will be and cannot be pressed.
class BuyAllButton extends StatelessWidget {
  const BuyAllButton({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final style = seasonText(
      context,
      size: 17,
      weight: 800,
      color: SeasonPalette.navy,
    );
    return Semantics(
      button: true,
      enabled: false,
      label: '${l10n.seasonBuyAll}, ${l10n.seasonSoon}',
      excludeSemantics: true,
      child: Container(
        key: const Key('season-buy-all'),
        margin: const EdgeInsets.only(top: 18),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
        decoration: BoxDecoration(
          color: SeasonPalette.gold,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(color: SeasonPalette.goldEdge, offset: Offset(0, 5)),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          spacing: 8,
          children: [
            Flexible(child: Text(l10n.seasonBuyAll, style: style)),
            Text(l10n.seasonSoon, style: style),
          ],
        ),
      ),
    );
  }
}
