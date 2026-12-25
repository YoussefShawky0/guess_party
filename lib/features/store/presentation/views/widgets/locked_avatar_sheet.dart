import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/services/avatar_trial_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/features/store/presentation/cubit/store_cubit.dart';
import 'package:guess_party/features/store/presentation/views/widgets/locked_avatar_header.dart';
import 'package:guess_party/features/store/presentation/views/widgets/locked_avatar_message.dart';
import 'package:guess_party/features/store/presentation/views/widgets/locked_avatar_pack_info.dart';
import 'package:guess_party/features/store/presentation/views/widgets/store_product_card.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/game_button.dart';

/// How the locked-avatar sheet ended. A dismissed sheet is null.
enum LockedAvatarOutcome {
  /// The pack was bought (or the trial earned): the avatar can be used now.
  usable,

  /// "See the store".
  openStore,
}

/// Opens the sheet for a locked [avatarId] after the picker closed. Pops with
/// a [LockedAvatarOutcome], or null.
///
/// [trialService] null means no trial at all (Shared-Device seats): the ad
/// button is never offered. The sheet runs its own [StoreCubit], closed with
/// the sheet.
Future<LockedAvatarOutcome?> showLockedAvatarSheet(
  BuildContext context, {
  required String avatarId,
  required StoreService storeService,
  required AnalyticsService analytics,
  AvatarTrialService? trialService,
}) {
  return showModalBottomSheet<LockedAvatarOutcome>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    backgroundColor: AppColors.of(context).surface,
    constraints: const BoxConstraints(maxWidth: 600),
    builder: (_) => BlocProvider(
      create: (_) => StoreCubit(
        service: storeService,
        analytics: analytics,
        trialService: trialService,
      ),
      child: LockedAvatarSheet(
        avatarId: avatarId,
        analytics: analytics,
        trialService: trialService,
      ),
    ),
  );
}

/// A small sales page for one locked avatar: the avatar large, its pack, the
/// store's own price, and (profile only) one optional ad for a 24-hour trial.
/// Needs a [StoreCubit] above it.
class LockedAvatarSheet extends StatefulWidget {
  const LockedAvatarSheet({
    super.key,
    required this.avatarId,
    required this.analytics,
    this.trialService,
  });

  final String avatarId;
  final AnalyticsService analytics;

  /// Null: no trial is offered, whatever the avatar.
  final AvatarTrialService? trialService;

  @override
  State<LockedAvatarSheet> createState() => _LockedAvatarSheetState();
}

class _LockedAvatarSheetState extends State<LockedAvatarSheet> {
  StreamSubscription<AvatarTrialSnapshot>? _trialChanges;
  bool _watching = false;
  bool _adUnavailable = false;
  bool _purchaseFailed = false;
  bool _closing = false;

  StoreProduct? get _pack => StoreSnapshot.productForAvatar(widget.avatarId);

  @override
  void initState() {
    super.initState();
    _trialChanges = widget.trialService?.changes.listen((_) {
      if (mounted) setState(() {});
    });
    final pack = _pack;
    if (pack != null) _track(AvatarSheetStep.opened, pack);
    // Bought a moment ago (or by the time this opened): nothing to sell.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || pack == null) return;
      if (context.read<StoreCubit>().state.snapshot.has(pack)) {
        _close(LockedAvatarOutcome.usable);
      }
    });
  }

  @override
  void dispose() {
    _trialChanges?.cancel();
    super.dispose();
  }

  void _track(AvatarSheetStep step, StoreProduct pack) =>
      widget.analytics.track(AvatarSheetEvent(step: step, product: pack));

  /// False as soon as the sheet starts closing, however it was closed. It
  /// stays mounted until the closing animation ends.
  bool get _isOpen =>
      mounted && !_closing && (ModalRoute.of(context)?.isCurrent ?? false);

  void _close(LockedAvatarOutcome outcome) {
    // A second pop would take the screen under the sheet with it.
    if (!_isOpen) return;
    _closing = true;
    Navigator.of(context).pop(outcome);
  }

  void _buy(StoreCubit cubit, StoreProduct pack) {
    if (_watching) return;
    setState(() {
      _purchaseFailed = false;
      _adUnavailable = false;
    });
    _track(AvatarSheetStep.checkoutStarted, pack);
    unawaited(cubit.buy(pack));
  }

  Future<void> _watch(StoreProduct pack) async {
    final service = widget.trialService;
    if (service == null || _watching) return;
    if (!service.canOffer(widget.avatarId)) {
      setState(() {});
      return;
    }
    setState(() {
      _watching = true;
      _adUnavailable = false;
      _purchaseFailed = false;
    });
    _track(AvatarSheetStep.trialStarted, pack);
    final result = await service.watch(
      widget.avatarId,
      isCancelled: () => !_isOpen,
    );
    // The reward is saved by the service whatever happens to this widget.
    _track(switch (result) {
      AvatarTrialResult.earned => AvatarSheetStep.trialEarned,
      AvatarTrialResult.dismissed => AvatarSheetStep.trialDismissed,
      AvatarTrialResult.unavailable => AvatarSheetStep.trialUnavailable,
    }, pack);
    if (!mounted) return;
    switch (result) {
      case AvatarTrialResult.earned:
        // If something covers the sheet it stays open: leave it usable.
        setState(() => _watching = false);
        _close(LockedAvatarOutcome.usable);
      case AvatarTrialResult.dismissed:
        // Closing the ad early is the player's choice: say nothing.
        setState(() => _watching = false);
      case AvatarTrialResult.unavailable:
        setState(() {
          _watching = false;
          _adUnavailable = true;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = GameTokens.of(context);
    final colors = AppColors.of(context);
    final pack = _pack;
    final cubit = context.read<StoreCubit>();
    final number = AvatarCatalog.allIds.indexOf(widget.avatarId) + 1;
    final packTitle = switch (pack) {
      StoreProduct.avatarPack01 => l10n.storeDisguisesTitle,
      StoreProduct.avatarPack02 => l10n.storeAnimalsTitle,
      _ => null,
    };
    final packBody = switch (pack) {
      StoreProduct.avatarPack01 => l10n.storeDisguisesBody,
      StoreProduct.avatarPack02 => l10n.storeAnimalsBody,
      _ => null,
    };
    final packAvatars = switch (pack) {
      StoreProduct.avatarPack01 => AvatarCatalog.disguiseIds,
      StoreProduct.avatarPack02 => AvatarCatalog.animalIds,
      _ => const <String>[],
    };

    return MultiBlocListener(
      listeners: [
        BlocListener<StoreCubit, StoreState>(
          listenWhen: (before, now) =>
              pack != null &&
              !before.snapshot.has(pack) &&
              now.snapshot.has(pack),
          listener: (context, state) => _close(LockedAvatarOutcome.usable),
        ),
        BlocListener<StoreCubit, StoreState>(
          listenWhen: (before, now) => before.outcomeSeq != now.outcomeSeq,
          listener: (context, state) {
            if (state.outcome?.kind == StoreOutcomeKind.failed) {
              setState(() => _purchaseFailed = true);
            }
          },
        ),
      ],
      child: BlocBuilder<StoreCubit, StoreState>(
        builder: (context, state) {
          final snapshot = state.snapshot;
          final trial = widget.trialService;
          final offerTrial =
              pack != null &&
              trial != null &&
              (_watching || trial.canOffer(widget.avatarId));

          return SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: EdgeInsetsDirectional.fromSTEB(
                tokens.spacing.xl,
                0,
                tokens.spacing.xl,
                tokens.spacing.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LockedAvatarHeader(
                    avatarId: widget.avatarId,
                    number: number,
                    packTitle: packTitle,
                  ),
                  if (packTitle != null) ...[
                    LockedAvatarPackInfo(
                      avatarId: widget.avatarId,
                      title: packTitle,
                      body: packBody!,
                      packAvatars: packAvatars,
                    ),
                    StoreProductAction(
                      product: pack!,
                      snapshot: snapshot,
                      variant: GameButtonVariant.primary,
                      semanticHint: l10n.lockedAvatarBuyHint(packTitle),
                      enabled: !_watching,
                      onBuy: () => _buy(cubit, pack),
                    ),
                  ],
                  if (_purchaseFailed)
                    LockedAvatarMessage(
                      key: const Key('locked-purchase-failed'),
                      icon: Icons.error_outline_rounded,
                      color: AppColors.error,
                      text: l10n.storePurchaseFailed,
                    ),
                  if (offerTrial) ...[
                    SizedBox(height: tokens.spacing.md),
                    GameButton(
                      key: const Key('locked-watch-ad'),
                      label: l10n.lockedAvatarWatchAd,
                      size: GameButtonSize.md,
                      variant: GameButtonVariant.secondary,
                      icon: const Icon(Icons.ondemand_video_rounded),
                      isLoading: _watching,
                      onPressed: snapshot.buying == null
                          ? () => _watch(pack)
                          : null,
                    ),
                  ],
                  if (_adUnavailable)
                    LockedAvatarMessage(
                      key: const Key('locked-ad-unavailable'),
                      icon: Icons.info_outline_rounded,
                      color: colors.textSecondary,
                      text: l10n.lockedAvatarAdUnavailable,
                    ),
                  SizedBox(height: tokens.spacing.sm),
                  TextButton(
                    key: const Key('locked-see-store'),
                    onPressed: () => _close(LockedAvatarOutcome.openStore),
                    child: Text(
                      l10n.lockedAvatarSeeStore,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
