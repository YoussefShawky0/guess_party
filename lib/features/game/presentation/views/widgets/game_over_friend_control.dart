import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/friends/presentation/cubit/room_friends_cubit.dart';

import 'friend_add_control.dart';

/// The "add friend" control of one player. Relations are keyed by the players
/// row id; it rebuilds only when that player's relation or busy flag changes.
class GameOverFriendControl extends StatelessWidget {
  const GameOverFriendControl({
    super.key,
    required this.cubit,
    required this.player,
    required this.onAdd,
  });

  final RoomFriendsCubit cubit;
  final Player player;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RoomFriendsCubit, RoomFriendsState>(
      bloc: cubit,
      buildWhen: (a, b) =>
          a.relations[player.id] != b.relations[player.id] ||
          a.busyPlayerIds.contains(player.id) !=
              b.busyPlayerIds.contains(player.id),
      builder: (context, state) => FriendAddControl(
        name: player.username,
        relation: state.relations[player.id],
        busy: state.busyPlayerIds.contains(player.id),
        onPressed: onAdd,
      ),
    );
  }
}
