import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/features/store/presentation/cubit/store_cubit.dart';
import 'package:guess_party/features/store/presentation/views/widgets/store_bundle_card.dart';
import 'package:guess_party/features/store/presentation/views/widgets/store_notes.dart';
import 'package:guess_party/features/store/presentation/views/widgets/store_product_row.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/feature_icon.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// The scrolling part of the store: the Party Pass card, then flat rows.
class StoreContent extends StatelessWidget {
  const StoreContent({
    super.key,
    required this.state,
    required this.shown,
    required this.savingPercent,
    required this.onBuy,
    required this.onRestore,
    this.onReset,
  });

  final StoreState state;

  /// Products to list, in display order.
  final List<StoreProduct> shown;
  final int? savingPercent;
  final void Function(StoreProduct product) onBuy;
  final VoidCallback onRestore;
  final Future<void> Function()? onReset;

  static String _title(AppLocalizations l10n, StoreProduct product) =>
      switch (product) {
        StoreProduct.partyPass => l10n.storePassTitle,
        StoreProduct.removeAds => l10n.storeRemoveAdsTitle,
        StoreProduct.avatarPack01 => l10n.storeDisguisesTitle,
        StoreProduct.avatarPack02 => l10n.storeAnimalsTitle,
      };

  static String _body(AppLocalizations l10n, StoreProduct product) =>
      switch (product) {
        StoreProduct.partyPass => '',
        StoreProduct.removeAds => l10n.storeRemoveAdsBody,
        StoreProduct.avatarPack01 => l10n.storePackLine(
          AvatarCatalog.disguiseIds.length,
        ),
        StoreProduct.avatarPack02 => l10n.storePackLine(
          AvatarCatalog.animalIds.length,
        ),
      };

  static String? _face(StoreProduct product) => switch (product) {
    StoreProduct.avatarPack01 => AvatarCatalog.disguiseIds.first,
    StoreProduct.avatarPack02 => AvatarCatalog.animalIds.first,
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final snapshot = state.snapshot;
    final rows = [
      for (final product in shown)
        if (product != StoreProduct.partyPass) product,
    ];
    // Only a store that answered can say there is nothing left to buy.
    final everythingOwned =
        snapshot.availability == StoreAvailability.available &&
        snapshot.pending.isEmpty &&
        shown.every(snapshot.has);

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
      children: [
        if (snapshot.isTestStore) ...[
          const StoreTestBanner(),
          const SizedBox(height: 12),
        ],
        if (snapshot.availability == StoreAvailability.loading)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  key: Key('store-loading-more'),
                  strokeWidth: 3,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        if (snapshot.availability == StoreAvailability.unavailable)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: StoreUnavailableNote(
              restoring: state.restoring,
              onRetry: onRestore,
            ),
          ),
        if (everythingOwned)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              l10n.storeAllOwned,
              key: const Key('store-all-owned'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontSize: 18,
                color: AppColors.of(context).textPrimary,
              ),
            ),
          ),
        if (shown.contains(StoreProduct.partyPass))
          StoreBundleCard(
            snapshot: snapshot,
            savingPercent: savingPercent,
            onBuy: () => onBuy(StoreProduct.partyPass),
          ),
        for (var i = 0; i < rows.length; i++)
          StoreProductRow(
            key: Key('store-card-${rows[i].id}'),
            product: rows[i],
            title: _title(l10n, rows[i]),
            body: _body(l10n, rows[i]),
            avatarId: _face(rows[i]),
            icon: rows[i] == StoreProduct.removeAds ? GameFeature.noads : null,
            snapshot: snapshot,
            first: i == 0,
            onBuy: () => onBuy(rows[i]),
          ),
        if (shown.contains(StoreProduct.removeAds) &&
            !snapshot.has(StoreProduct.removeAds))
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              l10n.storeAdsOptional,
              key: const Key('store-ads-optional'),
              textAlign: TextAlign.center,
              style: softText(context),
            ),
          ),
        if (snapshot.isTestStore && onReset != null)
          Center(
            child: TextButton(
              key: const Key('store-reset'),
              onPressed: () async {
                try {
                  await onReset!();
                } catch (_) {
                  // Test builds only; the screen follows the service anyway.
                }
              },
              child: Text(l10n.storeResetTest),
            ),
          ),
      ],
    );
  }
}
