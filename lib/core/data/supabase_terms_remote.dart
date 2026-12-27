import 'package:guess_party/core/services/terms_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseTermsRemote implements TermsRemote {
  const SupabaseTermsRemote(this._client);

  final SupabaseClient _client;

  @override
  Future<int> fetchVersion() async {
    final version = await _client.rpc<dynamic>('get_my_terms_version');
    return version is num ? version.toInt() : 0;
  }

  @override
  Future<void> accept(int version) =>
      _client.rpc<void>('accept_terms', params: {'p_version': version});
}
