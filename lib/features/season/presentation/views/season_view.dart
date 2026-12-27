import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/season/domain/entities/season_snapshot.dart';
import 'package:guess_party/features/season/domain/repositories/season_repository.dart';
import 'package:guess_party/features/season/presentation/cubit/season_cubit.dart';
import 'package:guess_party/features/season/presentation/season_art.dart';
import 'package:guess_party/features/season/presentation/widgets/coin_amount.dart';
import 'package:guess_party/features/season/presentation/widgets/season_cards.dart';
import 'package:guess_party/features/season/presentation/widgets/season_hero.dart';
import 'package:guess_party/features/season/presentation/widgets/season_item_tile.dart';
import 'package:guess_party/features/season/presentation/widgets/season_notice.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/features/season/presentation/season_palette.dart';

/// Puts a season avatar on the account's picture. True when it was saved.
typedef WearAvatar = Future<bool> Function(String avatarId);

/// The season's shop: the legendary, what is for sale, the road gift and the
/// whole set. Buying asks once and then trusts the server's answer.
class SeasonView extends StatefulWidget {
  const SeasonView({
    super.key,
    required this.userId,
    required this.name,
    this.avatarId,
    this.onWear,
  });

  final String userId;
  final String name;
  final String? avatarId;

  /// Without it a bought character is not offered for wearing.
  final WearAvatar? onWear;

  @override
  State<SeasonView> createState() => _SeasonViewState();
}

class _SeasonViewState extends State<SeasonView> {
  /// Not state to draw: it only keeps a second tap out.
  bool _buying = false;

  @override
  void initState() {
    super.initState();
    unawaited(context.read<SeasonCubit>().sync());
  }

  void _say(String text, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          action: action,
          duration: Duration(seconds: action == null ? 4 : 8),
        ),
      );
  }

  Future<void> _tap(SeasonSnapshot snapshot, SeasonItem item) async {
    if (_buying || item.owned) return;
    final l10n = context.l10n;
    final price = item.price!;
    if (snapshot.coins < price) {
      _say(l10n.seasonNeedMore(price - snapshot.coins));
      return;
    }
    final name = SeasonArt.itemName(l10n, item.id);
    // Held from the first tap until the answer, so that a second tap cannot
    // open a second dialog.
    _buying = true;
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (_) =>
            _BuyDialog(name: name, price: price, left: snapshot.coins - price),
      );
      if (!mounted || confirmed != true) return;
      final refusal = await context.read<SeasonCubit>().buy(item);
      if (!mounted) return;
      _afterBuying(item, name, refusal);
    } finally {
      _buying = false;
    }
  }

  void _afterBuying(SeasonItem item, String name, SeasonRefusal? refusal) {
    final l10n = context.l10n;
    switch (refusal) {
      case null:
        final wear = widget.onWear;
        _say(
          l10n.seasonBought(name),
          action: item.kind == SeasonItemKind.avatar && wear != null
              ? SnackBarAction(
                  label: l10n.seasonWearNow,
                  onPressed: () => unawaited(_wear(item, name, wear)),
                )
              : null,
        );
      case SeasonRefusal.priceChanged:
        _say(l10n.seasonPriceChanged);
      case SeasonRefusal.notEnoughCoins:
        final coins = context.read<SeasonCubit>().state.snapshot?.coins ?? 0;
        _say(l10n.seasonNeedMore((item.price! - coins).clamp(1, 1 << 30)));
        unawaited(context.read<SeasonCubit>().sync());
      case SeasonRefusal.itemOwned:
        _say(l10n.seasonAlreadyOwned);
        unawaited(context.read<SeasonCubit>().sync());
      default:
        _say(l10n.seasonActionFailed);
    }
  }

  Future<void> _switch(SeasonItem item, bool on) async {
    final refusal = await context.read<SeasonCubit>().setExtras(
      victoryId: on ? item.lookId : 'none',
    );
    if (!mounted || refusal == null) return;
    _say(context.l10n.seasonActionFailed);
  }

  Future<void> _wear(SeasonItem item, String name, WearAvatar wear) async {
    // The snack bar outlives the page that showed it.
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final saved = await wear(item.lookId);
    if (!mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(saved ? l10n.seasonWorn(name) : l10n.seasonWearFailed),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    return Scaffold(
      backgroundColor: colors.background,
      body: BlocBuilder<SeasonCubit, SeasonState>(
        builder: (context, state) {
          final snapshot = state.snapshot;
          if (snapshot == null) {
            return SeasonNotice(
              title: l10n.seasonPharaohsName,
              loading: state.isLoading,
              message: state.isLoading ? null : l10n.seasonUnavailable,
              action: state.isLoading ? null : l10n.retry,
              onAction: () => unawaited(context.read<SeasonCubit>().sync()),
            );
          }
          final season = snapshot.headline;
          if (season == null) {
            return SeasonNotice(
              title: l10n.seasonPharaohsName,
              message: l10n.seasonNoRoad,
            );
          }
          final upcoming = season.status == SeasonStatus.upcoming;
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SeasonHero(
                  name: SeasonArt.name(l10n, season.id),
                  subtitle: _subtitle(l10n, season, snapshot.serverNow),
                  coins: snapshot.coins,
                ),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        0,
                        16,
                        24 + MediaQuery.paddingOf(context).bottom,
                      ),
                      child: upcoming
                          ? _NotStarted(season: season)
                          : _Shop(
                              season: season,
                              coins: snapshot.coins,
                              userId: widget.userId,
                              name: widget.name,
                              avatarId: widget.avatarId,
                              onTap: (item) => unawaited(_tap(snapshot, item)),
                              victoryId: snapshot.victoryId,
                              canSwitch: !state.isSaving,
                              onSwitch: (item, on) =>
                                  unawaited(_switch(item, on)),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  String? _subtitle(AppLocalizations l10n, Season season, DateTime now) {
    if (season.status == SeasonStatus.upcoming) {
      return SeasonArt.startsOn(l10n, season.startDay);
    }
    final days = season.daysLeft(now);
    return season.status == SeasonStatus.current && days > 0
        ? l10n.framesDaysLeft(days)
        : null;
  }
}

class _Shop extends StatelessWidget {
  const _Shop({
    required this.season,
    required this.coins,
    required this.userId,
    required this.name,
    required this.avatarId,
    required this.onTap,
    required this.victoryId,
    required this.canSwitch,
    required this.onSwitch,
  });

  final Season season;
  final int coins;
  final String userId;
  final String name;
  final String? avatarId;
  final ValueChanged<SeasonItem> onTap;
  final String? victoryId;
  final bool canSwitch;
  final void Function(SeasonItem item, bool on) onSwitch;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final legendary = season.itemsOfKind(SeasonItemKind.legendary).firstOrNull;
    final sold = season.itemsForSale.toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (legendary == null)
          const SizedBox(height: 16)
        else
          LegendaryCard(item: legendary, season: season),
        for (var i = 0; i < sold.length; i += 2)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [
                  for (final item in sold.skip(i).take(2))
                    Expanded(
                      child: SeasonItemTile(
                        key: Key('season-item-${item.id}'),
                        item: item,
                        coins: coins,
                        onTap: () => onTap(item),
                        switchedOn: victoryId == item.lookId,
                        onSwitch: canSwitch ? (on) => onSwitch(item, on) : null,
                      ),
                    ),
                  if (sold.length - i == 1) const Spacer(),
                ],
              ),
            ),
          ),
        if (season.item('royal') != null)
          RoyalGift(userId: userId, name: name, avatarId: avatarId),
        const BuyAllButton(),
        Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Text(
            l10n.seasonLegendaryNote,
            textAlign: TextAlign.center,
            style: seasonText(
              context,
              size: 14,
              color: AppColors.of(context).textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

class _NotStarted extends StatelessWidget {
  const _NotStarted({required this.season});

  final Season season;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Text(
        context.l10n.seasonNotStarted,
        key: const Key('season-not-started'),
        textAlign: TextAlign.center,
        style: seasonText(
          context,
          size: 18,
          weight: 700,
          color: colors.textPrimary,
        ),
      ),
    );
  }
}

class _BuyDialog extends StatelessWidget {
  const _BuyDialog({
    required this.name,
    required this.price,
    required this.left,
  });

  final String name;
  final int price;
  final int left;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    Widget line(String label, int amount) => Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: seasonText(context, size: 16, color: colors.textSecondary),
          ),
        ),
        CoinAmount(amount, color: colors.textPrimary),
      ],
    );
    return AlertDialog(
      title: Text(l10n.seasonBuyTitle(name)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          line(l10n.seasonBuyPays, price),
          line(l10n.seasonBuyKeep, left),
        ],
      ),
      actions: [
        TextButton(
          key: const Key('season-buy-cancel'),
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.cancel),
        ),
        TextButton(
          key: const Key('season-buy-confirm'),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.seasonBuyConfirm),
        ),
      ],
    );
  }
}
