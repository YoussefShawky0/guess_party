import 'package:guess_party/core/constants/game_constants.dart';
import 'package:guess_party/features/room/domain/entities/rematch_seed.dart';
import 'package:guess_party/features/room/domain/room_setup.dart';

/// The settings of one mode while the form is open.
class CreateRoomDraft {
  CreateRoomDraft({
    this.rounds = GameConstants.defaultRounds,
    this.hintSeconds = GameConstants.hintPhaseDurationSeconds,
    this.maxPlayers = RoomSetupLimits.maxPlayers,
    this.category,
  });

  factory CreateRoomDraft.fromSaved(RoomSettings saved) => CreateRoomDraft(
    rounds: saved.rounds.clamp(
      RoomSetupLimits.minRounds,
      RoomSetupLimits.maxRounds,
    ),
    hintSeconds: RoomSetupLimits.hintSecondsOptions.contains(saved.hintSeconds)
        ? saved.hintSeconds
        : GameConstants.hintPhaseDurationSeconds,
    maxPlayers: saved.maxPlayers.clamp(
      RoomSetupLimits.minPlayers,
      RoomSetupLimits.maxPlayers,
    ),
    category: saved.category,
  );

  /// A rematch is handed on as it was, even when it is not among the options.
  factory CreateRoomDraft.fromSeed(RematchSeed seed) => CreateRoomDraft(
    rounds: seed.maxRounds,
    hintSeconds: seed.roundDuration,
    maxPlayers: seed.maxPlayers,
    category: seed.category,
  );

  int rounds;
  int hintSeconds;
  int maxPlayers;

  /// Null is "Surprise us".
  String? category;
}

/// What was sent, kept for when the room exists.
class CreateRoomSubmission {
  const CreateRoomSubmission({
    required this.mode,
    required this.settings,
    required this.playedCategory,
    this.group,
  });

  final String mode;
  final RoomSettings settings;
  final String playedCategory;
  final LocalGroup? group;
}
