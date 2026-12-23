import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/features/cups/domain/entities/cup_detail.dart';
import 'package:guess_party/features/cups/domain/entities/cup_summary.dart';
import 'package:guess_party/features/cups/domain/entities/room_cup.dart';

abstract class CupsRepository {
  /// Returns the id of the new cup.
  ResultFuture<String> createCup(String name);

  /// [code] as typed; the server ignores case, spaces and dashes. Returns the
  /// cup id, also when I am a member already.
  ResultFuture<String> joinCup(String code);

  /// Also succeeds when I have left already.
  ResultVoid leaveCup(String cupId);

  ResultFuture<MyCups> getMyCups();

  /// Fails with `AppErrorCode.cupNotFound` when I am not a member.
  ResultFuture<CupDetail> getCup(String cupId);

  /// Host of a waiting online room only. A null [cupId] clears the cup.
  ResultFuture<RoomCup> setRoomCup({required String roomId, String? cupId});

  /// For players of the room. Asking after the room finished also stores the
  /// room's results, so the first Game Over to ask is what records them.
  ResultFuture<RoomCup> getRoomCup(String roomId);
}
