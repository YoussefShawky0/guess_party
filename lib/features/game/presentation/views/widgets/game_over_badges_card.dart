import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/features/stats/presentation/cubit/player_stats_cubit.dart';
import 'package:guess_party/features/stats/presentation/views/widgets/new_badges_card.dart';

/// The badges this game unlocked, or nothing when there are none.
class GameOverBadgesCard extends StatelessWidget {
  const GameOverBadgesCard({super.key, required this.cubit});

  final PlayerStatsCubit cubit;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PlayerStatsCubit, PlayerStatsState>(
      bloc: cubit,
      builder: (context, state) {
        if (state is! StatsLoaded || state.newBadges.isEmpty) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsetsDirectional.only(bottom: 16),
          child: NewBadgesCard(badges: state.newBadges),
        );
      },
    );
  }
}
