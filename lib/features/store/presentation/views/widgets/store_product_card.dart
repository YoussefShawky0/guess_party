import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/small_game_button.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// Store prices are shown as the store wrote them. Latin prices stay left to
/// right inside Arabic text; a price in Arabic script keeps the inherited
/// direction.
TextDirection? _priceDirection(String price) =>
    RegExp(r'[֐-ࣿ]').hasMatch(price) ? null : TextDirection.ltr;

/// What a product offers right now: its price button, Owned, Pending or a
/// spinner. Shared by the store and the locked-avatar sheet.
///
/// With [compact] it fits at the end of a store row: a fixed-width button,
/// and Owned or Pending as a short label (the Pending explanation goes in the
/// row itself).
class StoreProductAction extends StatelessWidget {
  const StoreProductAction({
    super.key,
    required this.product,
    required this.snapshot,
    required this.onBuy,
    this.variant,
    this.size = GameButtonSize.md,
    this.semanticHint,
    this.enabled = true,
    this.compact = false,
  });

  final StoreProduct product;
  final StoreSnapshot snapshot;
  final VoidCallback onBuy;

  /// False greys the price button out (for example while an ad is loading).
  final bool enabled;

  /// Defaults to primary for the Party Pass and secondary for the rest.
  final GameButtonVariant? variant;
  final GameButtonSize size;
  final String? semanticHint;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textStyle = Theme.of(
      context,
    ).textTheme.labelLarge?.copyWith(color: AppColors.of(context).textPrimary);

    if (snapshot.has(product)) {
      return Row(
        key: Key('store-owned-${product.id}'),
        mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
        children: [
          const Icon(Icons.check_circle, color: AppColors.success, size: 20),
          const SizedBox(width: 8),
          if (compact)
            Text(l10n.storeOwned, style: textStyle)
          else
            Expanded(child: Text(l10n.storeOwned, style: textStyle)),
        ],
      );
    }

    if (snapshot.pending.contains(product)) {
      final label = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.hourglass_bottom,
            color: AppColors.warning,
            size: 20,
          ),
          const SizedBox(width: 8),
          Flexible(child: Text(l10n.storePending, style: textStyle)),
        ],
      );
      if (compact) {
        return KeyedSubtree(
          key: Key('store-pending-${product.id}'),
          child: label,
        );
      }
      return Column(
        key: Key('store-pending-${product.id}'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          label,
          const SizedBox(height: 4),
          Text(
            l10n.storePendingBody,
            style: softText(
              context,
              color: AppColors.of(context).textSecondary,
            ),
          ),
        ],
      );
    }

    final offer = snapshot.offers[product];
    if (offer == null) return const SizedBox.shrink();
    final onPressed = snapshot.buying == null && enabled ? onBuy : null;
    final isLoading = snapshot.buying == product;
    final Widget button = compact
        ? SmallGameButton(
            key: Key('store-buy-${product.id}'),
            label: offer.price,
            width: 92,
            isLoading: isLoading,
            onPressed: onPressed,
          )
        : GameButton(
            key: Key('store-buy-${product.id}'),
            label: offer.price,
            size: size,
            variant:
                variant ??
                (product == StoreProduct.partyPass
                    ? GameButtonVariant.primary
                    : GameButtonVariant.secondary),
            semanticHint: semanticHint,
            isLoading: isLoading,
            onPressed: onPressed,
          );
    final direction = _priceDirection(offer.price);
    return direction == null
        ? button
        : Directionality(textDirection: direction, child: button);
  }
}
