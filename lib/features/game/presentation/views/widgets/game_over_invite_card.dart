import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/features/room/presentation/cubit/rematch_invite_cubit.dart';

import 'rematch_invite_card.dart';

/// The host's rematch invite, shown while [cubit] has one open or is joining.
class GameOverInviteCard extends StatelessWidget {
  const GameOverInviteCard({
    super.key,
    required this.cubit,
    required this.hostName,
  });

  final RematchInviteCubit cubit;
  final String hostName;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RematchInviteCubit, RematchInviteState>(
      bloc: cubit,
      builder: (context, state) {
        if (state is! RematchInvited && state is! RematchJoining) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsetsDirectional.only(bottom: 16),
          child: RematchInviteCard(
            hostName: hostName,
            isJoining: state is RematchJoining,
            onJoin: () => cubit.accept(),
            onDecline: () => cubit.decline(),
          ),
        );
      },
    );
  }
}
