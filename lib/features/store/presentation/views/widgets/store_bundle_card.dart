import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/features/store/presentation/views/widgets/store_product_card.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// The Party Pass: the purple card on top of the store. Same purple in both
/// themes, always with light text. [savingPercent] is null unless it was
/// worked out from real prices.
class StoreBundleCard extends StatelessWidget {
  const StoreBundleCard({
    super.key,
    required this.snapshot,
    required this.onBuy,
    this.savingPercent,
  });

  final StoreSnapshot snapshot;
  final VoidCallback onBuy;
  final int? savingPercent;

  static const _product = StoreProduct.partyPass;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final saving = savingPercent;
    final showSaving =
        saving != null &&
        snapshot.offers.containsKey(_product) &&
        !snapshot.has(_product);
    final faces =
        AvatarCatalog.disguiseIds.length + AvatarCatalog.animalIds.length;
    final disguises = AvatarCatalog.disguiseIds;
    final animals = AvatarCatalog.animalIds;

    // The card is purple in both themes, so everything inside uses the dark
    // colours of the theme.
    return Theme(
      data: theme.copyWith(
        extensions: const [AppColorsTheme.dark, GameTokens.dark],
      ),
      child: Builder(
        builder: (context) => Container(
          key: Key('store-card-${_product.id}'),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.stageVote,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _AvatarStack(
                key: Key('store-avatars-${_product.id}'),
                ids: [
                  disguises[0],
                  animals[0],
                  disguises[1],
                  animals[1],
                  disguises[2],
                ],
              ),
              const SizedBox(height: 8),
              Text(
                l10n.storePassTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontSize: 26,
                  height: 1.25,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                l10n.storePassBody,
                textAlign: TextAlign.center,
                style: softText(
                  context,
                  size: 14,
                  color: AppColors.textSecondary,
                ),
              ),
              // One line each: a number never shares a string with a price.
              Text(
                l10n.storePassFaces(faces),
                textAlign: TextAlign.center,
                style: softText(context, color: AppColors.textSecondary),
              ),
              Text(
                l10n.storePassOnePayment,
                textAlign: TextAlign.center,
                style: softText(context, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 11),
              StoreProductAction(
                product: _product,
                snapshot: snapshot,
                onBuy: onBuy,
                variant: GameButtonVariant.reward,
                size: GameButtonSize.lg,
              ),
              if (showSaving) ...[
                const SizedBox(height: 6),
                Text(
                  l10n.storeSaving(saving),
                  textAlign: TextAlign.center,
                  style: softText(context, color: Colors.white70),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Five faces side by side, the middle one bigger and on top.
class _AvatarStack extends StatelessWidget {
  const _AvatarStack({super.key, required this.ids});

  final List<String> ids;

  static const _small = 56.0;
  static const _big = 74.0;
  static const _overlap = 14.0;
  static const _ring = 3.0;

  @override
  Widget build(BuildContext context) {
    final middle = ids.length ~/ 2;
    final sizes = [
      for (var i = 0; i < ids.length; i++) i == middle ? _big : _small,
    ];
    final lefts = <double>[];
    var x = 0.0;
    for (final size in sizes) {
      lefts.add(x);
      x += size - _overlap;
    }
    final width = lefts.last + sizes.last;

    Widget face(int i) => PositionedDirectional(
      start: lefts[i],
      top: i == middle ? 0 : (_big - _small) / 2 - 3,
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.stageVote, width: _ring),
        ),
        child: PlayerAvatar(
          name: '',
          size: sizes[i] - _ring * 2,
          avatarId: ids[i],
        ),
      ),
    );

    return Center(
      child: SizedBox(
        width: width,
        height: _big,
        child: Stack(
          children: [
            for (var i = 0; i < ids.length; i++)
              if (i != middle) face(i),
            face(middle),
          ],
        ),
      ),
    );
  }
}
