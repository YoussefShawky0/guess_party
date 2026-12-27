// http is available through supabase_flutter and supplies the RPC test client.
// ignore_for_file: depend_on_referenced_packages

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/features/report/data/repositories/supabase_report_repository.dart';
import 'package:guess_party/features/report/domain/entities/report_category.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late SupabaseClient client;
  late List<({String path, Map<String, dynamic> body})> calls;

  SupabaseReportRepository repositoryAnswering(Response Function() answer) {
    calls = [];
    client = SupabaseClient(
      'http://localhost:54321',
      'test-key',
      httpClient: MockClient((request) async {
        calls.add((
          path: request.url.path,
          body: jsonDecode(request.body) as Map<String, dynamic>,
        ));
        final response = answer();
        return Response.bytes(
          response.bodyBytes,
          response.statusCode,
          headers: response.headers,
          request: request,
        );
      }),
    );
    return SupabaseReportRepository(client);
  }

  Response json(int status, Object body) => Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json'},
  );

  tearDown(() => client.dispose());

  test('a report sends the player row, the category and the message', () async {
    final repository = repositoryAnswering(() => json(200, 'report-id'));

    final result = await repository.reportPlayer(
      playerId: 'p1',
      category: ReportCategory.harassment,
      messageId: 'm1',
    );

    expect(result.isRight(), isTrue);
    expect(calls.single.path, '/rest/v1/rpc/report_player');
    expect(calls.single.body, {
      'p_player_id': 'p1',
      'p_category': 'harassment',
      'p_message_id': 'm1',
    });
  });

  test('a report about a player has no message key at all', () async {
    final repository = repositoryAnswering(() => json(200, 'report-id'));

    await repository.reportPlayer(
      playerId: 'p1',
      category: ReportCategory.name,
    );

    expect(calls.single.body.containsKey('p_message_id'), isFalse);
  });

  test('block sends only the player row', () async {
    // A void function answers with no content.
    final repository = repositoryAnswering(() => Response('', 204));

    final result = await repository.blockRoomPlayer('p1');

    expect(result.isRight(), isTrue);
    expect(calls.single.path, '/rest/v1/rpc/block_room_player');
    expect(calls.single.body, {'p_player_id': 'p1'});
  });

  for (final call
      in <(String, Future<dynamic> Function(SupabaseReportRepository))>[
        (
          'report',
          (r) => r.reportPlayer(playerId: 'p1', category: ReportCategory.spam),
        ),
        ('block', (r) => r.blockRoomPlayer('p1')),
      ]) {
    test('${call.$1}: a server without the function is "not available yet", '
        'never a success', () async {
      final repository = repositoryAnswering(
        () => json(404, {
          'code': 'PGRST202',
          'message': 'Could not find the function in the schema cache',
        }),
      );

      final result = await call.$2(repository) as dynamic;

      expect(result.isLeft(), isTrue);
      expect(
        result.fold((f) => f.code, (_) => null),
        AppErrorCode.featureUnavailable,
      );
    });
  }

  test('server codes keep their meaning', () async {
    final repository = repositoryAnswering(
      () => json(400, {'code': 'P0001', 'message': 'REPORT_RATE_LIMITED'}),
    );

    final result = await repository.reportPlayer(
      playerId: 'p1',
      category: ReportCategory.abuse,
    );

    expect(
      result.fold((f) => f.code, (_) => null),
      AppErrorCode.reportRateLimited,
    );
  });

  test('no network is a network error, not a success', () async {
    client = SupabaseClient(
      'http://localhost:54321',
      'test-key',
      httpClient: MockClient((_) async => throw ClientException('offline')),
    );

    final result = await SupabaseReportRepository(client).blockRoomPlayer('p1');

    expect(result.fold((f) => f.code, (_) => null), AppErrorCode.network);
  });
}
