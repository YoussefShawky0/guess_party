import 'package:equatable/equatable.dart';

/// Limits the server accepts and the choices the Create Room form offers.
abstract final class RoomSetupLimits {
  static const minPlayers = 4;
  static const maxPlayers = 10;
  static const minRounds = 3;
  static const maxRounds = 10;
  static const hintSecondsOptions = [300, 420, 600, 900];
}

/// The choices of one Create Room form.
class RoomSettings extends Equatable {
  const RoomSettings({
    this.category,
    this.rounds = 5,
    this.hintSeconds = 300,
    this.maxPlayers = RoomSetupLimits.maxPlayers,
  });

  /// Category key; null means "Surprise us".
  final String? category;
  final int rounds;

  /// Time for the hints phase of each round.
  final int hintSeconds;

  /// Online only: a Shared-Device room holds exactly the entered players.
  final int maxPlayers;

  @override
  List<Object?> get props => [category, rounds, hintSeconds, maxPlayers];
}

/// The last Shared-Device table, host first. Kept on this phone only.
class LocalGroup extends Equatable {
  const LocalGroup({required this.names, required this.avatarIds});

  final List<String> names;

  /// Same order and length as [names]; null where none was set.
  final List<String?> avatarIds;

  @override
  List<Object?> get props => [names, avatarIds];
}

/// What the phone remembers for one account.
class SavedRoomSetup extends Equatable {
  const SavedRoomSetup({
    this.lastMode,
    this.online,
    this.local,
    this.group,
    this.lastCategory,
  });

  final String? lastMode;
  final RoomSettings? online;
  final RoomSettings? local;
  final LocalGroup? group;

  /// The category really played last, also when it came from "Surprise us".
  final String? lastCategory;

  @override
  List<Object?> get props => [lastMode, online, local, group, lastCategory];
}

/// Never throws: a storage problem loads as an empty setup and loses a save.
abstract interface class RoomSetupStore {
  Future<SavedRoomSetup> load(String userId);

  /// Called once a room was really created. A null [group] keeps the old one.
  Future<void> saveCreated(
    String userId, {
    required String mode,
    required RoomSettings settings,
    required String playedCategory,
    LocalGroup? group,
  });

  Future<void> forgetGroup(String userId);
}

/// Remembers nothing.
class DisabledRoomSetupStore implements RoomSetupStore {
  const DisabledRoomSetupStore();

  @override
  Future<SavedRoomSetup> load(String userId) async => const SavedRoomSetup();

  @override
  Future<void> saveCreated(
    String userId, {
    required String mode,
    required RoomSettings settings,
    required String playedCategory,
    LocalGroup? group,
  }) async {}

  @override
  Future<void> forgetGroup(String userId) async {}
}
