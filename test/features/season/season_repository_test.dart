// http is available through supabase_flutter and supplies the RPC test client.
// ignore_for_file: depend_on_referenced_packages

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/season/data/repositories/season_repository_impl.dart';
import 'package:guess_party/features/season/domain/repositories/season_repository.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../helpers/season_fakes.dart';

void main() {
  late SupabaseClient client;
  late List<({String path, String body})> calls;

  SeasonRepositoryImpl answering(Response Function() answer) {
    calls = [];
    client = SupabaseClient(
      'http://localhost:54321',
      'test-key',
      httpClient: MockClient((request) async {
        calls.add((path: request.url.path, body: request.body));
        final response = answer();
        return Response.bytes(
          response.bodyBytes,
          response.statusCode,
          headers: response.headers,
          request: request,
        );
      }),
    );
    return SeasonRepositoryImpl(client: client);
  }

  Response ok(Object body) => Response(
    jsonEncode(body),
    200,
    headers: {'content-type': 'application/json'},
  );

  Response error(int status, String code, String message) => Response(
    jsonEncode({'code': code, 'message': message}),
    status,
    headers: {'content-type': 'application/json'},
  );

  SeasonRefusal? refusalOf(dynamic result) =>
      result.fold((failure) => (failure as SeasonFailure).refusal, (_) => null)
          as SeasonRefusal?;

  tearDown(() => client.dispose());

  test('sync reads the snapshot of the contract', () async {
    final repository = answering(() => ok(contractJson));

    final result = await repository.sync();

    expect(calls.single.path, '/rest/v1/rpc/sync_my_season');
    expect(result.getOrElse(() => throw StateError('no snapshot')).coins, 166);
  });

  test('buying sends the item and the price the player saw', () async {
    final repository = answering(() => ok(contractJson));

    await repository.buyItem('hippo', 90);

    expect(calls.single.path, '/rest/v1/rpc/buy_season_item');
    expect(jsonDecode(calls.single.body), {
      'p_item_id': 'hippo',
      'p_price': 90,
    });
  });

  test('choosing a road and reading an album use their own calls', () async {
    final repository = answering(
      () => ok({
        'seasons': [
          {'id': 'pharaohs', 'completed_at': null, 'items': []},
        ],
      }),
    );

    final album = await repository.friendAlbum('f1');

    expect(calls.single.path, '/rest/v1/rpc/get_friend_album');
    expect(jsonDecode(calls.single.body), {'p_user_id': 'f1'});
    expect(album.isRight(), isTrue);

    final road = answering(() => ok(contractJson));
    await road.setRoad('pharaohs');
    expect(calls.single.path, '/rest/v1/rpc/set_my_road');
    expect(jsonDecode(calls.single.body), {'p_season_id': 'pharaohs'});

    calls.clear();
    final extras = answering(() => ok(contractJson));
    await extras.setExtras(nameColor: 'gold');
    expect(calls.single.path, '/rest/v1/rpc/set_my_extras');
    // A null keeps what is set; the server reads it as "keep".
    expect(jsonDecode(calls.single.body), {
      'p_name_color': 'gold',
      'p_victory_id': null,
    });
  });

  group('refusals', () {
    for (final (code, refusal) in [
      ('ITEM_NOT_FOUND', SeasonRefusal.itemNotFound),
      ('ITEM_OWNED', SeasonRefusal.itemOwned),
      ('ITEM_LOCKED', SeasonRefusal.itemLocked),
      ('PRICE_CHANGED', SeasonRefusal.priceChanged),
      ('NOT_ENOUGH_COINS', SeasonRefusal.notEnoughCoins),
      ('ROAD_UNAVAILABLE', SeasonRefusal.roadUnavailable),
      ('ALBUM_UNAVAILABLE', SeasonRefusal.albumUnavailable),
    ]) {
      test('$code is typed', () async {
        final repository = answering(() => error(400, 'P0001', code));
        expect(refusalOf(await repository.buyItem('hippo', 90)), refusal);
      });
    }

    test('an unknown refusal is "unavailable"', () async {
      final repository = answering(() => error(400, 'P0001', 'SOMETHING'));
      expect(refusalOf(await repository.sync()), SeasonRefusal.unavailable);
    });

    test('a function the server does not have is "missing"', () async {
      final repository = answering(
        () => error(404, 'PGRST202', 'Could not find the function'),
      );
      expect(refusalOf(await repository.sync()), SeasonRefusal.missing);
    });

    test('an answer that cannot be read is "unavailable"', () async {
      final repository = answering(() => ok({'coins': 'many'}));
      expect(refusalOf(await repository.sync()), SeasonRefusal.unavailable);
    });
  });
}
