import 'package:guess_party/core/services/store_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StoreStorage {
  const StoreStorage.play() : _key = 'play_store_owned_products';
  const StoreStorage.test() : _key = 'test_store_owned_products';

  final String _key;

  Future<Set<StoreProduct>> read({bool reload = false}) async {
    final prefs = await SharedPreferences.getInstance();
    if (reload) await prefs.reload();
    return {
      for (final id in prefs.getStringList(_key) ?? const <String>[])
        if (StoreProduct.fromId(id) case final product?) product,
    };
  }

  Future<void> save(Set<StoreProduct> owned) async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setStringList(_key, owned.map((p) => p.id).toList())) {
      throw StateError('Could not save store ownership');
    }
  }
}
