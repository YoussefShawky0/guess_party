import 'package:guess_party/core/utils/blocked_text.dart';
import 'package:guess_party/features/room/domain/entities/rematch_seed.dart';
import 'package:guess_party/features/room/presentation/cubit/room_cubit.dart';

import 'create_room_draft.dart';

/// Asks the cubit for the room the form describes: a rematch of [seed], or a
/// new room.
void sendCreateRoom(
  RoomCubit cubit, {
  required CreateRoomSubmission submission,
  required String profileUsername,
  RematchSeed? seed,
}) {
  final settings = submission.settings;
  final group = submission.group;
  final username = BlockedText.contains(profileUsername)
      ? 'Player'
      : profileUsername;
  final maxPlayers = group?.names.length ?? settings.maxPlayers;
  if (seed != null) {
    cubit.createRematch(
      seed: seed,
      category: submission.playedCategory,
      maxRounds: settings.rounds,
      maxPlayers: maxPlayers,
      roundDuration: settings.hintSeconds,
      username: username,
      localPlayerAvatarIds: group?.avatarIds,
      localPlayerNames: group?.names,
    );
    return;
  }
  cubit.createNewRoom(
    category: submission.playedCategory,
    maxRounds: settings.rounds,
    username: username,
    maxPlayers: maxPlayers,
    roundDuration: settings.hintSeconds,
    gameMode: submission.mode,
    localPlayerAvatarIds: group?.avatarIds,
    localPlayerNames: group?.names,
  );
}
