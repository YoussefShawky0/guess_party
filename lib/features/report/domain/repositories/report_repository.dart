import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/features/report/domain/entities/report_category.dart';

/// Both calls take the `players` row id of someone in an Online room the
/// caller also belongs to. Account ids never leave the server.
abstract interface class ReportRepository {
  /// [messageId] is set when the report is about one chat message.
  ResultVoid reportPlayer({
    required String playerId,
    required ReportCategory category,
    String? messageId,
  });

  ResultVoid blockRoomPlayer(String playerId);
}
