import 'package:guess_party/features/challenges/data/models/weekly_challenges_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract class ChallengesRemoteDataSource {
  Future<WeeklyChallengesModel> sync();
}

class ChallengesRemoteDataSourceImpl implements ChallengesRemoteDataSource {
  ChallengesRemoteDataSourceImpl({required this.client});

  final SupabaseClient client;

  @override
  Future<WeeklyChallengesModel> sync() async => WeeklyChallengesModel.fromJson(
    await client.rpc('sync_my_weekly_challenges'),
  );
}
