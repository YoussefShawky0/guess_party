import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/season/domain/entities/season_snapshot.dart';
import 'package:guess_party/features/season/presentation/cubit/season_cubit.dart';
import 'package:guess_party/features/season/presentation/season_art.dart';
import 'package:guess_party/features/season/presentation/season_palette.dart';
import 'package:guess_party/features/season/presentation/widgets/road_board.dart';
import 'package:guess_party/features/season/presentation/widgets/road_hero.dart';
import 'package:guess_party/features/season/presentation/widgets/season_notice.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/l10n/l10n.dart';

/// "Month road": 30 steps, one prize now and then, and a bag of coins at the
/// end. Everything comes from [SeasonCubit]; the page only draws it.
class RoadView extends StatefulWidget {
  const RoadView({
    super.key,
    required this.userId,
    required this.name,
    required this.onOpenSeason,
    this.avatarId,
  });

  final String userId;
  final String name;
  final String? avatarId;
  final VoidCallback onOpenSeason;

  @override
  State<RoadView> createState() => _RoadViewState();
}

class _RoadViewState extends State<RoadView> {
  @override
  void initState() {
    super.initState();
    final cubit = context.read<SeasonCubit>();
    unawaited(cubit.sync());
    WidgetsBinding.instance.addPostFrameCallback((_) => _tellGains());
  }

  /// One short line for the coins and steps of a plain day. Never a popup.
  void _tellGains() {
    if (!mounted) return;
    final cubit = context.read<SeasonCubit>();
    final coins = cubit.state.unseenCoins;
    final steps = cubit.state.unseenSteps;
    if (coins == 0 && steps == 0) return;
    final l10n = context.l10n;
    final text = coins > 0 && steps > 0
        ? l10n.seasonGainBoth(coins, steps)
        : coins > 0
        ? l10n.seasonGainCoins(coins)
        : l10n.seasonGainSteps(steps);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
    cubit.acknowledgeGains();
  }

  Future<void> _chooseRoad(String seasonId) async {
    final cubit = context.read<SeasonCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final text = context.l10n.seasonRoadChangeFailed;
    final refusal = await cubit.chooseRoad(seasonId);
    if (!mounted || refusal == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    return Scaffold(
      backgroundColor: colors.background,
      body: BlocConsumer<SeasonCubit, SeasonState>(
        listenWhen: (before, now) =>
            (now.unseenCoins > 0 || now.unseenSteps > 0) &&
            (now.unseenCoins != before.unseenCoins ||
                now.unseenSteps != before.unseenSteps),
        listener: (context, _) => _tellGains(),
        builder: (context, state) {
          final snapshot = state.snapshot;
          if (snapshot == null) {
            return SeasonNotice(
              title: l10n.seasonRoadTitle,
              loading: state.isLoading,
              message: state.isLoading ? null : l10n.seasonUnavailable,
              action: state.isLoading ? null : l10n.retry,
              onAction: () => unawaited(context.read<SeasonCubit>().sync()),
            );
          }
          final season = snapshot.road;
          if (season == null) {
            return SeasonNotice(
              title: l10n.seasonRoadTitle,
              message: l10n.seasonNoRoad,
            );
          }
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RoadHero(
                  name: SeasonArt.name(l10n, season.id),
                  subtitle: _subtitle(l10n, season),
                  coins: snapshot.coins,
                  onSeason: widget.onOpenSeason,
                ),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Padding(
                      padding: EdgeInsets.only(
                        bottom: 16 + MediaQuery.paddingOf(context).bottom,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (snapshot.openRoads.length > 1)
                            RoadChooser(
                              roads: snapshot.openRoads,
                              chosen: snapshot.roadSeasonId,
                              busy: state.isSaving,
                              onChoose: _chooseRoad,
                            ),
                          if (season.status == SeasonStatus.upcoming)
                            _NotStarted(season: season)
                          else ...[
                            RoadBoard(
                              steps: season.steps,
                              userId: widget.userId,
                              name: widget.name,
                              avatarId: widget.avatarId,
                            ),
                            const _Rules(),
                          ],
                        ],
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

  String _subtitle(AppLocalizations l10n, Season season) {
    if (season.status == SeasonStatus.upcoming) {
      return SeasonArt.startsOn(l10n, season.startDay);
    }
    if (season.isRoadFinished) return l10n.seasonRoadDone;
    return l10n.seasonStepsLeft(Season.roadLength - season.steps);
  }
}

/// Which of the unfinished roads moves with the next step. Public so that it
/// can be tested with roads this build has no art for.
class RoadChooser extends StatelessWidget {
  const RoadChooser({
    super.key,
    required this.roads,
    required this.chosen,
    required this.busy,
    required this.onChoose,
  });

  final List<Season> roads;
  final String? chosen;
  final bool busy;
  final ValueChanged<String> onChoose;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.seasonRoadWhich,
            style: seasonText(
              context,
              size: 14,
              weight: 700,
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final road in roads)
                Semantics(
                  button: true,
                  selected: road.id == chosen,
                  excludeSemantics: true,
                  label: SeasonArt.name(l10n, road.id),
                  onTap: busy || road.id == chosen
                      ? null
                      : () => onChoose(road.id),
                  child: Material(
                    key: Key('road-choice-${road.id}'),
                    color: road.id == chosen
                        ? SeasonPalette.gold
                        : colors.surface,
                    borderRadius: BorderRadius.circular(24),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(24),
                      onTap: busy || road.id == chosen
                          ? null
                          : () => onChoose(road.id),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 6,
                          ),
                          child: Center(
                            widthFactor: 1,
                            child: Text(
                              SeasonArt.name(l10n, road.id),
                              style: seasonText(
                                context,
                                size: 16,
                                weight: 700,
                                color: road.id == chosen
                                    ? SeasonPalette.navy
                                    : colors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NotStarted extends StatelessWidget {
  const _NotStarted({required this.season});

  final Season season;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
      child: Column(
        children: [
          Text(
            l10n.seasonNotStarted,
            key: const Key('road-not-started'),
            textAlign: TextAlign.center,
            style: seasonText(
              context,
              size: 18,
              weight: 700,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            SeasonArt.startsOn(l10n, season.startDay),
            textAlign: TextAlign.center,
            style: seasonText(
              context,
              size: 16,
              weight: 600,
              color: SeasonPalette.goldText(context),
            ),
          ),
        ],
      ),
    );
  }
}

/// How steps are earned: two lines, as in the drawing.
class _Rules extends StatelessWidget {
  const _Rules();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    Widget line(String rule, String gain) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Expanded(
          child: Text(
            rule,
            style: seasonText(
              context,
              size: 14.5,
              weight: 800,
              color: colors.textPrimary,
            ),
          ),
        ),
        Expanded(
          child: Text(
            gain,
            textAlign: TextAlign.end,
            style: seasonText(
              context,
              size: 14.5,
              weight: 700,
              color: SeasonPalette.goldText(context),
            ),
          ),
        ),
      ],
    );
    return Container(
      key: const Key('road-rules'),
      margin: const EdgeInsets.fromLTRB(16, 9, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        spacing: 6,
        children: [
          line(l10n.seasonRuleDaily, l10n.seasonRuleDailyGain),
          line(l10n.seasonRuleWeekend, l10n.seasonRuleWeekendGain),
        ],
      ),
    );
  }
}
