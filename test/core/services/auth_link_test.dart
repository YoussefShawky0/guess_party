import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/services/auth_link.dart';

void main() {
  group('decideAuthLink', () {
    final table = <String, Uri>{
      'right link': Uri.parse(
        'io.supabase.guessparty://login-callback?code=a1',
      ),
    };
    test('the right link with a code is accepted', () {
      final decision = decideAuthLink(table['right link']!);
      expect(decision, isA<AcceptAuthCode>());
      expect((decision as AcceptAuthCode).code, 'a1');
    });

    test('a trailing slash is the same address', () {
      expect(
        decideAuthLink(
          Uri.parse('io.supabase.guessparty://login-callback/?code=a1'),
        ),
        isA<AcceptAuthCode>(),
      );
    });

    final ignored = <String, String>{
      'wrong host': 'io.supabase.guessparty://other?code=a1',
      'wrong scheme': 'https://login-callback?code=a1',
      'another app scheme': 'io.supabase.other://login-callback?code=a1',
      'a path': 'io.supabase.guessparty://login-callback/x?code=a1',
      'tokens in the fragment':
          'io.supabase.guessparty://login-callback#access_token=a&refresh_token=b',
      'access token in the query':
          'io.supabase.guessparty://login-callback?access_token=a',
      'refresh token in the query':
          'io.supabase.guessparty://login-callback?refresh_token=b',
      'refresh token in the fragment':
          'io.supabase.guessparty://login-callback#refresh_token=b',
      'code plus tokens in the query':
          'io.supabase.guessparty://login-callback?code=a1&access_token=a',
      'code plus tokens in the fragment':
          'io.supabase.guessparty://login-callback?code=a1#refresh_token=b',
      'error plus tokens':
          'io.supabase.guessparty://login-callback?error=x&access_token=a',
      'nothing': 'io.supabase.guessparty://login-callback',
      'an empty link': '',
      'an empty code': 'io.supabase.guessparty://login-callback?code=',
      'a code in the fragment':
          'io.supabase.guessparty://login-callback#code=a1',
      'a wrong host with an error':
          'io.supabase.guessparty://other?error=access_denied',
      'malformed percent-encoding':
          'io.supabase.guessparty://login-callback?code=%FF',
      'malformed percent-encoding in the fragment':
          'io.supabase.guessparty://login-callback#code=%FF',
    };
    for (final entry in ignored.entries) {
      test('${entry.key} is ignored', () {
        expect(decideAuthLink(Uri.parse(entry.value)), isA<IgnoreAuthLink>());
      });
    }

    final errors = <String, String>{
      'an error in the query':
          'io.supabase.guessparty://login-callback?error=access_denied',
      'an error in the fragment':
          'io.supabase.guessparty://login-callback#error=access_denied&error_code=otp_expired',
      'an error description only':
          'io.supabase.guessparty://login-callback#error_description=Link+expired',
      'an error code only':
          'io.supabase.guessparty://login-callback?error_code=otp_expired',
      'an error plus a code':
          'io.supabase.guessparty://login-callback?error=x&code=a1',
    };
    for (final entry in errors.entries) {
      test('${entry.key} shows the error', () {
        expect(
          decideAuthLink(Uri.parse(entry.value)),
          isA<ShowAuthLinkError>(),
        );
      });
    }
  });

  group('AuthLinkHandler', () {
    late StreamController<Uri> links;
    late List<String> exchanged;
    late int errors;
    Object? exchangeFailure;
    late AuthLinkHandler handler;

    setUp(() {
      links = StreamController<Uri>.broadcast();
      exchanged = [];
      errors = 0;
      exchangeFailure = null;
      handler = AuthLinkHandler(
        links: links.stream,
        exchange: (code) async {
          exchanged.add(code);
          if (exchangeFailure != null) throw exchangeFailure!;
        },
        onError: () => errors++,
      )..start();
    });

    tearDown(() async {
      await handler.close();
      await links.close();
    });

    Future<void> send(String link) async {
      links.add(Uri.parse(link));
      await Future<void>.delayed(Duration.zero);
    }

    test('a code is exchanged once, a repeat of it is dropped', () async {
      await send('io.supabase.guessparty://login-callback?code=a1');
      await send('io.supabase.guessparty://login-callback?code=a1');
      expect(exchanged, ['a1']);
      expect(errors, 0);
    });

    test('links that carry tokens or come from elsewhere do nothing', () async {
      await send('io.supabase.guessparty://login-callback#access_token=a');
      await send('https://example.com/?code=a1');
      await send('io.supabase.guessparty://login-callback');
      expect(exchanged, isEmpty);
      expect(errors, 0);
    });

    test('an error link tells the player and exchanges nothing', () async {
      await send(
        'io.supabase.guessparty://login-callback#error_code=otp_expired',
      );
      expect(exchanged, isEmpty);
      expect(errors, 1);
    });

    test('a failed exchange tells the player once', () async {
      exchangeFailure = StateError('no verifier on this phone');
      await send('io.supabase.guessparty://login-callback?code=a1');
      expect(errors, 1);
    });

    test('a code lost to the network works again with the same link', () async {
      exchangeFailure = const SocketException('offline');
      await send('io.supabase.guessparty://login-callback?code=a1');
      exchangeFailure = null;
      await send('io.supabase.guessparty://login-callback?code=a1');
      await send('io.supabase.guessparty://login-callback?code=a1');
      expect(exchanged, ['a1', 'a1']);
    });

    test('a failed exchange does not stop later links', () async {
      exchangeFailure = StateError('no verifier on this phone');
      await send('io.supabase.guessparty://login-callback?code=a1');
      exchangeFailure = null;
      await send('io.supabase.guessparty://login-callback?code=b2');
      expect(exchanged, ['a1', 'b2']);
    });

    test('a stream error is swallowed', () async {
      links.addError(StateError('platform'));
      await Future<void>.delayed(Duration.zero);
      expect(errors, 0);
    });

    test('nothing is handled after close', () async {
      await handler.close();
      await send('io.supabase.guessparty://login-callback?code=a1');
      expect(exchanged, isEmpty);
    });
  });
}
