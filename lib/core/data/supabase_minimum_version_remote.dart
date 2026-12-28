import 'package:guess_party/core/services/app_version_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Callable before sign-in. Only the platform is sent, never the version.
class SupabaseMinimumVersionRemote implements MinimumVersionRemote {
  const SupabaseMinimumVersionRemote(this._client);

  final SupabaseClient _client;

  @override
  Future<Object?> fetchMinimum(String platform) => _client.rpc<dynamic>(
    'get_minimum_app_version',
    params: {'p_platform': platform},
  );
}
