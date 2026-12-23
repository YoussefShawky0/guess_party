import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/features/store/presentation/cubit/store_cubit.dart';
import 'package:guess_party/features/store/presentation/views/widgets/store_product_card.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/animated_game_background.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/game_button.dart';

/// How much cheaper the Party Pass is than the three products it contains,
/// as a whole percent rounded down. Null unless all four offers share one
/// currency and the saving is 5% or more. Compared in minor units so a price
/// like 19.99 never rounds the wrong way.
int? partyPassSavingPercent(Map<StoreProduct, StoreOffer> offers) {
  final pass = offers[StoreProduct.partyPass];
  final parts = [
    offers[StoreProduct.removeAds],
    offers[StoreProduct.avatarPack01],
    offers[StoreProduct.avatarPack02],
  ];
  if (pass == null || parts.contains(null)) return null;
  final currency = pass.currencyCode;
  if (parts.any((offer) => offer!.currencyCode != currency)) return null;
  int minor(StoreOffer offer) => (offer.rawPrice * 100).round();
  final sum = parts.fold<int>(0, (total, offer) => total + minor(offer!));
  final passMinor = minor(pass);
  if (sum <= 0 || passMinor <= 0 || passMinor >= sum) return null;
  final percent = (sum - passMinor) * 100 ~/ sum;
  return percent >= 5 ? percent : null;
}

/// Party Pass first, then Remove ads and the two avatar packs. Needs a
/// [StoreCubit] above it. [onReset] is given only for a test store that can
/// forget its purchases.
class StoreView extends StatelessWidget {
  const StoreView({super.key, this.onReset});

  final Future<void> Function()? onReset;

  static const _order = [
    StoreProduct.partyPass,
    StoreProduct.removeAds,
    StoreProduct.avatarPack01,
    StoreProduct.avatarPack02,
  ];

  static bool _visible(StoreSnapshot snapshot, StoreProduct product) =>
      snapshot.offers.containsKey(product) ||
      snapshot.has(product) ||
      snapshot.pending.contains(product);

  void _say(BuildContext context, String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final l10n = context.l10n;

    return MultiBlocListener(
      listeners: [
        // One message per finished checkout. The cubit never clears
        // `outcome`, so only a new `outcomeSeq` counts.
        BlocListener<StoreCubit, StoreState>(
          listenWhen: (a, b) => a.outcomeSeq != b.outcomeSeq,
          listener: (context, state) {
            final text = switch (state.outcome?.kind) {
              StoreOutcomeKind.purchased => l10n.storePurchased,
              StoreOutcomeKind.pending => l10n.storePurchasePending,
              StoreOutcomeKind.failed => l10n.storePurchaseFailed,
              StoreOutcomeKind.cancelled || null => null,
            };
            if (text != null) _say(context, text);
          },
        ),
        BlocListener<StoreCubit, StoreState>(
          listenWhen: (a, b) => a.restoreSeq != b.restoreSeq,
          listener: (context, state) {
            final snapshot = state.snapshot;
            final found =
                snapshot.owned.isNotEmpty || snapshot.pending.isNotEmpty;
            _say(
              context,
              state.restored != true
                  ? l10n.storeRestoreUnreachable
                  : found
                  ? l10n.storeRestoreFound
                  : l10n.storeRestoreNothing,
            );
          },
        ),
      ],
      child: Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          title: Text(l10n.storeTitle),
          backgroundColor: colors.background,
          foregroundColor: colors.textPrimary,
          elevation: 0,
        ),
        body: AnimatedGameBackground(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: BlocBuilder<StoreCubit, StoreState>(
                builder: (context, state) => _body(context, state),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, StoreState state) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final cubit = context.read<StoreCubit>();
    final snapshot = state.snapshot;
    final shown = [
      for (final product in _order)
        if (_visible(snapshot, product)) product,
    ];

    if (shown.isEmpty) {
      if (snapshot.availability == StoreAvailability.loading) {
        return Center(
          child: CircularProgressIndicator(
            key: const Key('store-loading'),
            color: AppColors.primary,
          ),
        );
      }
      // Also "available but nothing to sell": never a blank screen.
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          key: const Key('store-unavailable'),
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(Icons.storefront_outlined, size: 48, color: colors.textMuted),
            SizedBox(height: tokens.spacing.md),
            Text(
              l10n.storeUnavailable,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: tokens.spacing.lg),
            // Same call as "Restore purchases", so a retry that still cannot
            // reach the store says so in the snackbar.
            GameButton(
              key: const Key('store-try-again'),
              label: l10n.storeTryAgain,
              size: GameButtonSize.md,
              isLoading: state.restoring,
              onPressed: cubit.restore,
            ),
            if (snapshot.isTestStore) _testBanner(context, topGap: true),
          ],
        ),
      );
    }

    // Only a store that answered can say there is nothing left to buy.
    final everythingOwned =
        snapshot.availability == StoreAvailability.available &&
        snapshot.pending.isEmpty &&
        shown.every(snapshot.has);
    final saving = partyPassSavingPercent(snapshot.offers);

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 32),
      children: [
        if (snapshot.isTestStore) _testBanner(context),
        if (snapshot.availability == StoreAvailability.loading)
          Padding(
            padding: EdgeInsetsDirectional.only(bottom: tokens.spacing.md),
            child: Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  key: const Key('store-loading-more'),
                  strokeWidth: 3,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        if (snapshot.availability == StoreAvailability.unavailable)
          Padding(
            padding: EdgeInsetsDirectional.only(bottom: tokens.spacing.md),
            child: Column(
              key: const Key('store-unavailable-note'),
              children: [
                Text(
                  l10n.storeUnavailable,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.textSecondary),
                ),
                TextButton(
                  key: const Key('store-try-again'),
                  onPressed: state.restoring ? null : cubit.restore,
                  child: Text(l10n.storeTryAgain),
                ),
              ],
            ),
          ),
        if (everythingOwned)
          Padding(
            padding: EdgeInsetsDirectional.only(bottom: tokens.spacing.md),
            child: Text(
              l10n.storeAllOwned,
              key: const Key('store-all-owned'),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        for (final product in shown)
          StoreProductCard(
            key: Key('store-card-${product.id}'),
            product: product,
            title: switch (product) {
              StoreProduct.partyPass => l10n.storePassTitle,
              StoreProduct.removeAds => l10n.storeRemoveAdsTitle,
              StoreProduct.avatarPack01 => l10n.storeDisguisesTitle,
              StoreProduct.avatarPack02 => l10n.storeAnimalsTitle,
            },
            body: switch (product) {
              StoreProduct.partyPass => l10n.storePassBody,
              StoreProduct.removeAds => l10n.storeRemoveAdsBody,
              StoreProduct.avatarPack01 => l10n.storeDisguisesBody,
              StoreProduct.avatarPack02 => l10n.storeAnimalsBody,
            },
            avatarIds: switch (product) {
              StoreProduct.partyPass => [
                ...AvatarCatalog.disguiseIds.take(3),
                ...AvatarCatalog.animalIds.take(3),
              ],
              StoreProduct.avatarPack01 => AvatarCatalog.disguiseIds,
              StoreProduct.avatarPack02 => AvatarCatalog.animalIds,
              StoreProduct.removeAds => const [],
            },
            extraLines: product == StoreProduct.partyPass
                ? [
                    l10n.storePassFaces(
                      AvatarCatalog.disguiseIds.length +
                          AvatarCatalog.animalIds.length,
                    ),
                    l10n.storePassOnePayment,
                    if (saving != null &&
                        snapshot.offers.containsKey(product) &&
                        !snapshot.has(product))
                      l10n.storeSaving(saving),
                  ]
                : const [],
            snapshot: snapshot,
            onBuy: () => cubit.buy(product),
          ),
        SizedBox(height: tokens.spacing.sm),
        Center(
          child: TextButton(
            key: const Key('store-restore'),
            onPressed: state.restoring ? null : cubit.restore,
            child: state.restoring
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n.storeRestore),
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

  Widget _testBanner(BuildContext context, {bool topGap = false}) {
    final tokens = GameTokens.of(context);
    return Padding(
      padding: EdgeInsetsDirectional.only(
        top: topGap ? tokens.spacing.xl : 0,
        bottom: tokens.spacing.md,
      ),
      child: Container(
        key: const Key('store-test-banner'),
        padding: EdgeInsets.all(tokens.spacing.md),
        decoration: BoxDecoration(
          color: AppColors.warning.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(tokens.radius.md),
          border: Border.all(color: AppColors.warning),
        ),
        child: Row(
          children: [
            const Icon(Icons.science_outlined, color: AppColors.warning),
            SizedBox(width: tokens.spacing.md),
            Expanded(
              child: Text(
                context.l10n.storeTestBanner,
                style: TextStyle(
                  color: AppColors.of(context).textPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
