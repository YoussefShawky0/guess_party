import 'package:guess_party/features/cups/presentation/cubit/room_cup_cubit.dart';

class WaitingRoomCupBinding {
  RoomCupCubit? cubit;
  Set<String> _lastPlayerIds = const {};

  /// Returns true when the waiting view needs to mount the cup section.
  bool sync({
    required RoomCupCubit Function()? factory,
    required String? seed,
    required bool isHost,
    required Set<String> playerIds,
  }) {
    if (factory == null) return false;
    final current = cubit;
    if (current != null) {
      if (_lastPlayerIds.length == playerIds.length &&
          _lastPlayerIds.containsAll(playerIds)) {
        return false;
      }
      _lastPlayerIds = playerIds;
      _load(current);
      return false;
    }

    final RoomCupCubit created;
    try {
      created = cubit = factory();
    } catch (_) {
      return false;
    }
    _lastPlayerIds = playerIds;
    _load(created, seed: isHost ? seed : null, loadChoices: isHost);
    return true;
  }

  void _load(RoomCupCubit cubit, {String? seed, bool loadChoices = false}) {
    void ignore(Object _) {}
    try {
      if (seed != null) {
        cubit.keep(seed).catchError(ignore);
      } else {
        cubit.load().catchError(ignore);
      }
      if (loadChoices) cubit.loadChoices().catchError(ignore);
    } catch (_) {
      // Cup failures stay silent so the room can still start.
    }
  }
}
