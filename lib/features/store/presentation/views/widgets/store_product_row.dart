import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/features/store/presentation/views/widgets/store_product_card.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/feature_icon.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// One flat row of the store: pack face (or nothing), name, what it holds and
/// a compact price button. A thin line above it unless it is [first].
class StoreProductRow extends StatelessWidget {
  const StoreProductRow({
    super.key,
    required this.product,
    required this.title,
    required this.body,
    required this.snapshot,
    required this.onBuy,
    this.avatarId,
    this.icon,
    this.first = false,
  });

  final StoreProduct product;
  final String title;
  final String body;
  final StoreSnapshot snapshot;
  final VoidCallback onBuy;

  /// The face of a pack. Null (Remove ads): the slot stays empty so names line
  /// up.
  final String? avatarId;

  /// A drawn icon for a product with no face (Remove ads).
  final GameFeature? icon;
  final bool first;

  static const double _slot = 50;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final pending = snapshot.pending.contains(product);
    final id = avatarId;

    return DecoratedBox(
      decoration: BoxDecoration(
        border: first
            ? null
            : Border(
                top: BorderSide(
                  color: colors.textPrimary.withValues(alpha: 0.1),
                ),
              ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 2),
        child: Row(
          children: [
            SizedBox(
              width: _slot,
              height: _slot,
              child: id == null
                  ? (icon == null
                        ? null
                        : Center(child: FeatureIcon(icon!, size: 34)))
                  : PlayerAvatar(
                      key: Key('store-avatars-${product.id}'),
                      name: '',
                      size: _slot,
                      avatarId: id,
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontSize: 16,
                      color: colors.textPrimary,
                    ),
                  ),
                  Text(body, style: softText(context)),
                  if (pending)
                    Text(
                      context.l10n.storePendingBody,
                      style: softText(context),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            StoreProductAction(
              product: product,
              snapshot: snapshot,
              onBuy: onBuy,
              compact: true,
            ),
          ],
        ),
      ),
    );
  }
}
