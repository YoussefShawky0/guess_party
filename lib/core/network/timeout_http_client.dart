import 'dart:async';

import 'package:http/http.dart' as http;

/// Gives every request a limit on the wait for the response, so no screen
/// waits for ever. A [TimeoutException] is mapped to a network error, like a
/// lost connection, and auth treats it as retryable. Only the wait for the
/// response headers is limited; websockets do not use this client.
class TimeoutHttpClient extends http.BaseClient {
  TimeoutHttpClient(this._inner, {this.timeout = const Duration(seconds: 20)});

  final http.Client _inner;
  final Duration timeout;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      _inner.send(request).timeout(timeout);

  @override
  void close() => _inner.close();
}
