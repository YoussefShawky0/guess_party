import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/network/timeout_http_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const limit = Duration(milliseconds: 40);

  test(
    'a request that never gets a response ends as a network error',
    () async {
      final never = Completer<http.Response>();
      final client = TimeoutHttpClient(
        MockClient((_) => never.future),
        timeout: limit,
      );

      final call = client.get(Uri.parse('https://example.test/rest'));

      await expectLater(call, throwsA(isA<TimeoutException>()));
      await call.then<void>(
        (_) {},
        onError: (Object e) {
          expect(appErrorCodeFrom(e), AppErrorCode.network);
        },
      );
    },
  );

  test('a normal response passes through untouched', () async {
    final client = TimeoutHttpClient(
      MockClient((_) async => http.Response('ok', 200)),
      timeout: limit,
    );

    final response = await client.get(Uri.parse('https://example.test/rest'));

    expect(response.statusCode, 200);
    expect(response.body, 'ok');
  });

  test('a slow answer inside the limit still works', () async {
    final client = TimeoutHttpClient(
      MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        return http.Response('late', 200);
      }),
      timeout: limit,
    );

    expect((await client.get(Uri.parse('https://example.test/'))).body, 'late');
  });
}
