import 'package:guess_party/features/cups/data/models/cup_detail_model.dart';
import 'package:guess_party/features/cups/data/models/cup_json.dart';
import 'package:guess_party/features/cups/data/models/my_cups_model.dart';
import 'package:guess_party/features/cups/data/models/room_cup_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract class CupsRemoteDataSource {
  Future<String> createCup(String name);
  Future<String> joinCup(String code);
  Future<void> leaveCup(String cupId);
  Future<MyCupsModel> getMyCups();
  Future<CupDetailModel> getCup(String cupId);
  Future<RoomCupModel> setRoomCup({required String roomId, String? cupId});
  Future<RoomCupModel> getRoomCup(String roomId);
}

class CupsRemoteDataSourceImpl implements CupsRemoteDataSource {
  CupsRemoteDataSourceImpl({required this.client});

  final SupabaseClient client;

  @override
  Future<String> createCup(String name) async =>
      _id(await client.rpc('create_cup', params: {'p_name': name}));

  @override
  Future<String> joinCup(String code) async =>
      _id(await client.rpc('join_cup', params: {'p_code': code}));

  @override
  Future<void> leaveCup(String cupId) async {
    await client.rpc('leave_cup', params: {'p_cup_id': cupId});
  }

  @override
  Future<MyCupsModel> getMyCups() async =>
      MyCupsModel.fromJson(await client.rpc('get_my_cups'));

  @override
  Future<CupDetailModel> getCup(String cupId) async => CupDetailModel.fromJson(
    await client.rpc('get_cup', params: {'p_cup_id': cupId}),
  );

  @override
  Future<RoomCupModel> setRoomCup({
    required String roomId,
    String? cupId,
  }) async => RoomCupModel.fromJson(
    await client.rpc(
      'set_room_cup',
      params: {'p_room_id': roomId, 'p_cup_id': cupId},
    ),
  );

  @override
  Future<RoomCupModel> getRoomCup(String roomId) async => RoomCupModel.fromJson(
    await client.rpc('get_room_cup', params: {'p_room_id': roomId}),
  );

  /// `{"id": "uuid"}`.
  String _id(Object? json) {
    if (json is Map) {
      final id = filledText(json['id']);
      if (id != null) return id;
    }
    throw const FormatException('Invalid cup id');
  }
}
