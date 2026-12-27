import 'package:dartz/dartz.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/features/report/domain/entities/report_category.dart';
import 'package:guess_party/features/report/domain/repositories/report_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseReportRepository implements ReportRepository {
  const SupabaseReportRepository(this._client);

  final SupabaseClient _client;

  @override
  ResultVoid reportPlayer({
    required String playerId,
    required ReportCategory category,
    String? messageId,
  }) => _call('report_player', {
    'p_player_id': playerId,
    'p_category': category.name,
    if (messageId != null) 'p_message_id': messageId,
  });

  @override
  ResultVoid blockRoomPlayer(String playerId) =>
      _call('block_room_player', {'p_player_id': playerId});

  ResultVoid _call(String function, Map<String, dynamic> params) async {
    try {
      await _client.rpc<dynamic>(function, params: params);
      return const Right(null);
    } on PostgrestException catch (error) {
      // An older database: say so, never pretend the call worked.
      final missing =
          error.code == 'PGRST202' ||
          (error.code == '42883' &&
              error.message.contains('public.$function('));
      return Left(
        missing
            ? ServerFailure(
                'Missing function $function',
                code: AppErrorCode.featureUnavailable,
              )
            : ServerFailure.from(error),
      );
    } catch (error) {
      return Left(ServerFailure.from(error));
    }
  }
}
