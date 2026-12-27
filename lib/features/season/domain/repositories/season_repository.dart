import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/features/season/domain/entities/season_album.dart';
import 'package:guess_party/features/season/domain/entities/season_snapshot.dart';

abstract interface class SeasonRepository {
  ResultFuture<SeasonSnapshot> sync();
  ResultFuture<SeasonSnapshot> buyItem(String itemId, int price);
  ResultFuture<SeasonSnapshot> setRoad(String seasonId);

  /// A null id keeps what is set; 'none' clears it.
  ResultFuture<SeasonSnapshot> setExtras({
    String? nameColor,
    String? victoryId,
  });
  ResultFuture<SeasonAlbum> friendAlbum(String userId);
}

/// Why a season call did not work. The server's refusals have codes; the
/// first two are not refusals.
enum SeasonRefusal {
  /// The server has no such function yet: every season entry stays hidden.
  missing,

  /// Anything else that went wrong, such as no connection.
  unavailable,
  itemNotFound,
  itemOwned,
  priceChanged,
  notEnoughCoins,
  roadUnavailable,
  itemLocked,
  albumUnavailable;

  static const _codes = {
    'ITEM_NOT_FOUND': itemNotFound,
    'ITEM_OWNED': itemOwned,
    'PRICE_CHANGED': priceChanged,
    'NOT_ENOUGH_COINS': notEnoughCoins,
    'ROAD_UNAVAILABLE': roadUnavailable,
    'ITEM_LOCKED': itemLocked,
    'ALBUM_UNAVAILABLE': albumUnavailable,
  };

  /// The refusal for the message of a server error, or [unavailable].
  static SeasonRefusal fromCode(String? code) => _codes[code] ?? unavailable;
}

class SeasonFailure extends Failure {
  const SeasonFailure(this.refusal) : super('Season request failed');

  final SeasonRefusal refusal;

  @override
  List<Object> get props => [refusal];
}
