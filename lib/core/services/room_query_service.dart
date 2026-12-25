import 'package:supabase_flutter/supabase_flutter.dart';

/// A word category as the server lists it.
class RoomCategory {
  const RoomCategory({
    required this.key,
    required this.name,
    this.icon = 'other',
  });

  final String key;
  final String name;

  /// Name of its drawing. The app may not know it (see `categoryPicture`).
  final String icon;
}

abstract interface class RoomQueryService {
  Future<String?> getRoomStatus(String roomId);

  /// In the order they are offered.
  Future<List<RoomCategory>> getActiveCategories();
}

class SupabaseRoomQueryService implements RoomQueryService {
  SupabaseRoomQueryService(this._client);

  final SupabaseClient _client;

  @override
  Future<String?> getRoomStatus(String roomId) async {
    final room = await _client
        .from('rooms')
        .select('status')
        .eq('id', roomId)
        .maybeSingle();
    return room?['status'] as String?;
  }

  @override
  Future<List<RoomCategory>> getActiveCategories() async {
    final rows = await _client
        .from('categories')
        .select('key, name, icon')
        .eq('is_active', true)
        .order('sort_order', ascending: true);
    return [
      for (final row in rows)
        RoomCategory(
          key: row['key'] as String,
          name: row['name'] as String,
          icon: row['icon'] as String,
        ),
    ];
  }
}
