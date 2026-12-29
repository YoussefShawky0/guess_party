import 'dart:async';

import 'package:http/http.dart' as http;

/// Gives every request a limit on the wait for the response, so no screen
/// waits for ever. A [TimeoutException] is mapped to a network error, like a
/// lost connection, and auth treats it as retryable. The wait for the response
/// headers and every pause inside the body are limited; websockets do not use
/// this client.
class TimeoutHttpClient extends http.BaseClient {
  TimeoutHttpClient(this._inner, {this.timeout = const Duration(seconds: 20)});

  final http.Client _inner;
  final Duration timeout;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final response = await _inner.send(request).timeout(timeout);
    return http.StreamedResponse(
      response.stream.timeout(
        timeout,
        onTimeout: (sink) {
          sink
            ..addError(TimeoutException('The response body stalled', timeout))
            ..close();
        },
      ),
      response.statusCode,
      contentLength: response.contentLength,
      request: response.request,
      headers: response.headers,
      isRedirect: response.isRedirect,
      persistentConnection: response.persistentConnection,
      reasonPhrase: response.reasonPhrase,
    );
  }

  @override
  void close() => _inner.close();
}
