// http is available through supabase_flutter and supplies the RPC test client.
// ignore_for_file: depend_on_referenced_packages

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/chat/data/repositories/supabase_chat_repository.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  const row = {
    'id': 'm1',
    'room_id': 'room',
    'round_id': 'round',
    'player_id': 'karim',
    'username': 'Karim',
    'content': 'Question',
    'created_at': '2026-12-25T12:00:00Z',
  };
  late SupabaseClient client;

  tearDown(() => client.dispose());

  test('history maps target ids, null fields and legacy rows', () async {
    client = SupabaseClient(
      'http://localhost:54321',
      'test-key',
      httpClient: MockClient((request) async {
        expect(request.url.path, '/rest/v1/rpc/list_chat_messages');
        return Response(
          jsonEncode([
            {...row, 'asked_player_id': 'ali', 'reply_to_id': null},
            {...row, 'reply_to_id': 'm1', 'asked_player_id': null},
            row,
          ]),
          200,
          headers: {'content-type': 'application/json'},
          request: request,
        );
      }),
    );
    final page = await SupabaseChatRepository(
      client,
    ).getMessages(roomId: 'room', roundId: 'round');
    expect(page.messages.map((m) => m.askedPlayerId), ['ali', null, null]);
    expect(page.messages.map((m) => m.replyToId), [null, 'm1', null]);
  });

  test(
    'send only supplies the target that was set and maps the RPC result',
    () async {
      final params = <Map<String, dynamic>>[];
      client = SupabaseClient(
        'http://localhost:54321',
        'test-key',
        httpClient: MockClient((request) async {
          expect(request.url.path, '/rest/v1/rpc/send_chat_message');
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          params.add(body);
          return Response(
            jsonEncode({
              ...row,
              if (body.containsKey('p_asked_player_id'))
                'asked_player_id': body['p_asked_player_id'],
              if (body.containsKey('p_reply_to_id'))
                'reply_to_id': body['p_reply_to_id'],
            }),
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }),
      );
      final repository = SupabaseChatRepository(client);
      final plain = await repository.sendMessage(
        roomId: 'room',
        roundId: 'round',
        content: 'Hello',
      );
      final ask = await repository.sendMessage(
        roomId: 'room',
        roundId: 'round',
        content: 'Question',
        askedPlayerId: 'ali',
      );
      final reply = await repository.sendMessage(
        roomId: 'room',
        roundId: 'round',
        content: 'Answer',
        replyToId: 'm1',
      );
      expect(
        params[0].keys,
        unorderedEquals(['p_room_id', 'p_round_id', 'p_content']),
      );
      expect(params[1]['p_asked_player_id'], 'ali');
      expect(params[1], isNot(contains('p_reply_to_id')));
      expect(params[2]['p_reply_to_id'], 'm1');
      expect(params[2], isNot(contains('p_asked_player_id')));
      expect(plain.askedPlayerId, isNull);
      expect(plain.replyToId, isNull);
      expect(ask.askedPlayerId, 'ali');
      expect(reply.replyToId, 'm1');
    },
  );
}
