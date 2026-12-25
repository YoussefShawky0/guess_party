import 'package:guess_party/core/constants/game_constants.dart';
import 'package:guess_party/features/challenges/presentation/cubit/challenges_cubit.dart';
import 'package:guess_party/features/cups/presentation/cubit/game_over_cup_cubit.dart';
import 'package:guess_party/features/friends/presentation/cubit/room_friends_cubit.dart';
import 'package:guess_party/features/room/presentation/cubit/rematch_invite_cubit.dart';
import 'package:guess_party/features/stats/presentation/cubit/player_stats_cubit.dart';

/// The optional cubits behind the results screen: rematch invite, badges,
/// friends, challenges and cup. Starts the ones that were asked for and closes
/// them all. Every extra may fail without breaking the results: a cubit that
/// can't be built or loaded just leaves its card out.
class GameOverExtras {
  GameOverExtras({
    required this.gameMode,
    required bool canInvite,
    RematchInviteCubit Function()? createRematchInviteCubit,
    PlayerStatsCubit Function()? createPlayerStatsCubit,
    RoomFriendsCubit Function()? createRoomFriendsCubit,
    ChallengesCubit Function()? createChallengesCubit,
    GameOverCupCubit Function()? createGameOverCupCubit,
  }) {
    if (canInvite) invite = createRematchInviteCubit!()..start();
    // Both modes: Shared-Device games count toward games and rounds played,
    // so they can unlock badges too. Fire and forget: the buttons never wait
    // for the stats.
    stats = createPlayerStatsCubit?.call()?..load();
    friends = _startOnline(createRoomFriendsCubit, (c) => c.load());
    challenges = _startOnline(createChallengesCubit, (c) => c.load());
    cup = _startOnline(createGameOverCupCubit, (c) => c.load());
  }

  final String gameMode;
  RematchInviteCubit? invite;
  PlayerStatsCubit? stats;
  RoomFriendsCubit? friends;
  ChallengesCubit? challenges;
  GameOverCupCubit? cup;

  /// Online Mode only, never in Shared-Device Mode, even when [create] is set.
  /// A failed build means no cubit; a failed load keeps the cubit with no
  /// data.
  T? _startOnline<T>(T Function()? create, Future<void> Function(T) load) {
    if (create == null || gameMode != GameConstants.gameModeOnline) {
      return null;
    }
    T? cubit;
    try {
      final built = cubit = create();
      load(built).catchError((_) {});
    } catch (_) {
      // Keeps the cubit (if it was built) with no data.
    }
    return cubit;
  }

  void close() {
    invite?.close();
    stats?.close();
    friends?.close();
    challenges?.close();
    cup?.close();
  }
}
