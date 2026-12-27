import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/features/report/domain/entities/report_category.dart';
import 'package:guess_party/features/report/domain/repositories/report_repository.dart';

typedef ReportCall = ({
  String playerId,
  ReportCategory category,
  String? messageId,
});

/// Records what the sheet asks for. Set [reportFailure] / [blockFailure] to
/// make the next calls fail, and [gate] to hold a report until it completes.
class FakeReportRepository implements ReportRepository {
  final reports = <ReportCall>[];
  final blocks = <String>[];
  AppErrorCode? reportFailure;
  AppErrorCode? blockFailure;
  Completer<void>? gate;

  @override
  ResultVoid reportPlayer({
    required String playerId,
    required ReportCategory category,
    String? messageId,
  }) async {
    reports.add((playerId: playerId, category: category, messageId: messageId));
    await gate?.future;
    return _result(reportFailure);
  }

  @override
  ResultVoid blockRoomPlayer(String playerId) async {
    blocks.add(playerId);
    return _result(blockFailure);
  }

  Either<Failure, void> _result(AppErrorCode? failure) => failure == null
      ? const Right(null)
      : Left(ServerFailure('fake', code: failure));
}
