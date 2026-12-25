import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/features/challenges/domain/entities/weekly_challenges.dart';
import 'package:guess_party/features/challenges/presentation/cubit/challenges_cubit.dart';
import 'package:guess_party/features/challenges/presentation/views/widgets/new_challenges_card.dart';

/// The challenges announced as complete that [state] can name, in order.
List<WeeklyChallenge> earnedChallenges(ChallengesState state) {
  final data = state.data;
  final announced = state.announcement?.keys ?? const [];
  return <WeeklyChallenge>[
    for (final key in announced)
      if (data?.challenge(key) case final WeeklyChallenge challenge) challenge,
  ];
}

/// "Challenge complete!" for this game, or nothing when none was earned.
class GameOverChallengesCard extends StatelessWidget {
  const GameOverChallengesCard({super.key, required this.cubit});

  final ChallengesCubit cubit;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ChallengesCubit, ChallengesState>(
      bloc: cubit,
      builder: (context, state) {
        final earned = earnedChallenges(state);
        if (earned.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsetsDirectional.only(bottom: 16),
          child: NewChallengesCard(challenges: earned),
        );
      },
    );
  }
}
