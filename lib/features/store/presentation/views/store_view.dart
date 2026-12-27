import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/features/season/presentation/widgets/season_banner.dart';
import 'package:guess_party/features/store/presentation/cubit/store_cubit.dart';
import 'package:guess_party/features/store/presentation/views/widgets/store_content.dart';
import 'package:guess_party/features/store/presentation/views/widgets/store_notes.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/page_header.dart';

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
        backgroundColor: AppColors.of(context).background,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                children: [
                  PageHeader(title: l10n.storeTitle),
                  SeasonBanner(
                    onOpen: () => context.push<void>(AppRoutes.season),
                  ),
                  Expanded(
                    child: BlocBuilder<StoreCubit, StoreState>(builder: _body),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, StoreState state) {
    final cubit = context.read<StoreCubit>();
    final snapshot = state.snapshot;
    final shown = [
      for (final product in _order)
        if (_visible(snapshot, product)) product,
    ];

    if (shown.isEmpty) {
      if (snapshot.availability == StoreAvailability.loading) {
        return const Center(
          child: CircularProgressIndicator(
            key: Key('store-loading'),
            color: AppColors.primary,
          ),
        );
      }
      // Also "available but nothing to sell": never a blank screen.
      return StoreUnavailableBody(
        restoring: state.restoring,
        onRetry: cubit.restore,
        showTestBanner: snapshot.isTestStore,
      );
    }

    return Column(
      children: [
        Expanded(
          child: StoreContent(
            state: state,
            shown: shown,
            savingPercent: partyPassSavingPercent(snapshot.offers),
            onBuy: cubit.buy,
            onRestore: cubit.restore,
            onReset: onReset,
          ),
        ),
        _RestoreButton(restoring: state.restoring, onPressed: cubit.restore),
      ],
    );
  }
}

/// "Restore purchases" as a text button under the list.
class _RestoreButton extends StatelessWidget {
  const _RestoreButton({required this.restoring, required this.onPressed});

  final bool restoring;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TextButton(
        key: const Key('store-restore'),
        onPressed: restoring ? null : onPressed,
        style: TextButton.styleFrom(minimumSize: const Size(88, 48)),
        child: restoring
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(
                context.l10n.storeRestore,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontSize: 15,
                  color: AppColors.of(context).textMuted,
                ),
              ),
      ),
    );
  }
}
