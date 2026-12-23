import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

/// One product: what it gives, the avatars it unlocks, and its state (price
/// button, Owned, Pending or a spinner). Only the Party Pass is primary.
class StoreProductCard extends StatelessWidget {
  const StoreProductCard({
    super.key,
    required this.product,
    required this.title,
    required this.body,
    required this.avatarIds,
    required this.extraLines,
    required this.snapshot,
    required this.onBuy,
  });

  final StoreProduct product;
  final String title;
  final String body;

  /// Shown in full so nobody buys blind.
  final List<String> avatarIds;

  /// Short plain lines under [body], each on its own line.
  final List<String> extraLines;
  final StoreSnapshot snapshot;
  final VoidCallback onBuy;

  /// Store prices are shown as the store wrote them. Latin prices stay left to
  /// right inside Arabic text; a price in Arabic script keeps the inherited
  /// direction.
  static TextDirection? priceDirection(String price) =>
      RegExp(r'[֐-ࣿ]').hasMatch(price) ? null : TextDirection.ltr;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final isPass = product == StoreProduct.partyPass;

    return Padding(
      padding: EdgeInsetsDirectional.only(bottom: tokens.spacing.md),
      child: Container(
        padding: EdgeInsets.all(tokens.spacing.lg),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(tokens.radius.md),
          border: Border.all(
            color: isPass ? AppColors.primary : colors.cardBorder,
            width: isPass ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: tokens.spacing.xs),
            Text(
              body,
              style: TextStyle(color: colors.textSecondary, fontSize: 14),
            ),
            if (avatarIds.isNotEmpty) ...[
              SizedBox(height: tokens.spacing.md),
              Wrap(
                key: Key('store-avatars-${product.id}'),
                spacing: tokens.spacing.sm,
                runSpacing: tokens.spacing.sm,
                children: [
                  for (final id in avatarIds)
                    PlayerAvatar(name: '', size: 36, avatarId: id),
                ],
              ),
            ],
            // One line each: a number never shares a string with a price.
            for (final line in extraLines) ...[
              SizedBox(height: tokens.spacing.sm),
              Text(
                line,
                style: TextStyle(color: colors.textMuted, fontSize: 13),
              ),
            ],
            SizedBox(height: tokens.spacing.md),
            StoreProductAction(
              product: product,
              snapshot: snapshot,
              onBuy: onBuy,
            ),
          ],
        ),
      ),
    );
  }
}

/// What a product offers right now: its price button, Owned, Pending or a
/// spinner. Shared by the store cards and the locked-avatar sheet.
class StoreProductAction extends StatelessWidget {
  const StoreProductAction({
    super.key,
    required this.product,
    required this.snapshot,
    required this.onBuy,
    this.variant,
    this.semanticHint,
    this.enabled = true,
  });

  final StoreProduct product;
  final StoreSnapshot snapshot;
  final VoidCallback onBuy;

  /// False greys the price button out (for example while an ad is loading).
  final bool enabled;

  /// Defaults to primary for the Party Pass and secondary for the rest.
  final GameButtonVariant? variant;
  final String? semanticHint;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);

    if (snapshot.has(product)) {
      return Row(
        key: Key('store-owned-${product.id}'),
        children: [
          const Icon(Icons.check_circle, color: AppColors.success, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              l10n.storeOwned,
              style: TextStyle(
                color: colors.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      );
    }

    if (snapshot.pending.contains(product)) {
      return Column(
        key: Key('store-pending-${product.id}'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.hourglass_bottom,
                color: AppColors.warning,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.storePending,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            l10n.storePendingBody,
            style: TextStyle(color: colors.textSecondary, fontSize: 13),
          ),
        ],
      );
    }

    final offer = snapshot.offers[product];
    if (offer == null) return const SizedBox.shrink();
    final buyingThis = snapshot.buying == product;
    final button = GameButton(
      key: Key('store-buy-${product.id}'),
      label: offer.price,
      size: GameButtonSize.md,
      variant:
          variant ??
          (product == StoreProduct.partyPass
              ? GameButtonVariant.primary
              : GameButtonVariant.secondary),
      semanticHint: semanticHint,
      isLoading: buyingThis,
      onPressed: snapshot.buying == null && enabled ? onBuy : null,
    );
    final direction = StoreProductCard.priceDirection(offer.price);
    return direction == null
        ? button
        : Directionality(textDirection: direction, child: button);
  }
}
