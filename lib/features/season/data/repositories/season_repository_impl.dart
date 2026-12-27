import 'package:dartz/dartz.dart';
import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/features/season/data/models/season_album_model.dart';
import 'package:guess_party/features/season/data/models/season_snapshot_model.dart';
import 'package:guess_party/features/season/domain/entities/season_album.dart';
import 'package:guess_party/features/season/domain/entities/season_snapshot.dart';
import 'package:guess_party/features/season/domain/repositories/season_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SeasonRepositoryImpl implements SeasonRepository {
  const SeasonRepositoryImpl({required SupabaseClient client})
    : _client = client;

  final SupabaseClient _client;

  @override
  ResultFuture<SeasonSnapshot> sync() =>
      _rpc('sync_my_season', null, SeasonSnapshotModel.fromJson);

  @override
  ResultFuture<SeasonSnapshot> buyItem(String itemId, int price) => _rpc(
    'buy_season_item',
    {'p_item_id': itemId, 'p_price': price},
    SeasonSnapshotModel.fromJson,
  );

  @override
  ResultFuture<SeasonSnapshot> setRoad(String seasonId) => _rpc('set_my_road', {
    'p_season_id': seasonId,
  }, SeasonSnapshotModel.fromJson);

  @override
  ResultFuture<SeasonSnapshot> setExtras({
    String? nameColor,
    String? victoryId,
  }) => _rpc('set_my_extras', {
    'p_name_color': nameColor,
    'p_victory_id': victoryId,
  }, SeasonSnapshotModel.fromJson);

  @override
  ResultFuture<SeasonAlbum> friendAlbum(String userId) => _rpc(
    'get_friend_album',
    {'p_user_id': userId},
    SeasonAlbumModel.fromJson,
  );

  Future<Either<SeasonFailure, T>> _rpc<T>(
    String name,
    Map<String, dynamic>? params,
    T Function(Map<String, dynamic>) parse,
  ) async {
    try {
      final json = await _client.rpc<Map<String, dynamic>>(
        name,
        params: params,
      );
      return Right(parse(json));
    } on PostgrestException catch (error) {
      if (error.code == 'PGRST202' ||
          (error.code == '42883' && error.message.contains('public.$name('))) {
        return const Left(SeasonFailure(SeasonRefusal.missing));
      }
      return Left(SeasonFailure(SeasonRefusal.fromCode(error.message)));
    } catch (_) {
      return const Left(SeasonFailure(SeasonRefusal.unavailable));
    }
  }
}
