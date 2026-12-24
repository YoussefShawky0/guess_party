// `http` is only here for its MockClient; it comes with supabase_flutter.
// ignore_for_file: depend_on_referenced_packages
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/features/auth/data/datasources/auth_api_client.dart';
import 'package:guess_party/features/home/data/datasources/home_remote_data_source.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Map<String, dynamic> _userJson({
  String? email = 'sam@example.com',
  bool anonymous = false,
  Map<String, dynamic> metadata = const {},
}) => {
  'id': 'u1',
  'aud': 'authenticated',
  'email': ?email,
  'created_at': '2026-01-01T00:00:00Z',
  'app_metadata': <String, dynamic>{},
  'user_metadata': metadata,
  'is_anonymous': anonymous,
};

/// A client that is signed in as [user] and answers every request with
/// [user]. [sent] collects the requests that go out.
Future<SupabaseClient> _client(
  Map<String, dynamic>? user, {
  List<http.Request>? sent,
}) async {
  final client = SupabaseClient(
    'https://example.supabase.co',
    'sb_publishable_test',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
    httpClient: MockClient((request) async {
      sent?.add(request);
      return http.Response(
        jsonEncode(user),
        200,
        headers: {'content-type': 'application/json'},
      );
    }),
  );
  if (user != null) {
    await client.auth.setInitialSession(
      jsonEncode({
        'access_token': 'token',
        'refresh_token': 'refresh',
        'token_type': 'bearer',
        'expires_in': 3600,
        'user': user,
      }),
    );
  }
  return client;
}

Map<String, dynamic> _body(http.Request request) =>
    jsonDecode(request.body) as Map<String, dynamic>;

void main() {
  group('SupabaseAuthApiClient', () {
    test(
      'updatePassword sends the password and clears the flag together',
      () async {
        final sent = <http.Request>[];
        final api = SupabaseAuthApiClient(
          await _client(
            _userJson(metadata: {needsPasswordKey: true}),
            sent: sent,
          ),
        );

        await api.updatePassword('password123');

        expect(sent, hasLength(1));
        expect(sent.single.method, 'PUT');
        final body = _body(sent.single);
        expect(body['password'], 'password123');
        expect(body['data'], {needsPasswordKey: false});
      },
    );

    test(
      'updateEmail sends the flag when a password is still missing',
      () async {
        final sent = <http.Request>[];
        final api = SupabaseAuthApiClient(
          await _client(_userJson(anonymous: true), sent: sent),
        );

        await api.updateEmail(
          email: 'a@example.com',
          displayName: 'Sam',
          needsPassword: true,
        );

        final body = _body(sent.single);
        expect(body['email'], 'a@example.com');
        expect((body['data'] as Map)[needsPasswordKey], isTrue);
        expect((body['data'] as Map)['display_name'], 'Sam');
      },
    );

    test(
      'updateEmail leaves the flag out for an account with a password',
      () async {
        final sent = <http.Request>[];
        final api = SupabaseAuthApiClient(
          await _client(_userJson(email: 'old@guessparty.com'), sent: sent),
        );

        await api.updateEmail(
          email: 'a@example.com',
          displayName: 'Sam',
          needsPassword: false,
        );

        expect(_body(sent.single)['data'], isNot(contains(needsPasswordKey)));
      },
    );
  });

  group('SupabaseAuthSessionService.needsPassword', () {
    Future<bool> needs(Map<String, dynamic>? user) async =>
        SupabaseAuthSessionService(await _client(user)).needsPassword;

    test('is true for a verified account that still has no password', () async {
      expect(await needs(_userJson(metadata: {needsPasswordKey: true})), true);
    });

    test('is false without the flag, with it cleared, or signed out', () async {
      expect(await needs(_userJson()), isFalse);
      expect(
        await needs(_userJson(metadata: {needsPasswordKey: false})),
        isFalse,
      );
      expect(await needs(null), isFalse);
    });

    test('ignores the flag for a guest', () async {
      expect(
        await needs(
          _userJson(
            email: null,
            anonymous: true,
            metadata: {needsPasswordKey: true},
          ),
        ),
        isFalse,
      );
    });

    test('ignores the flag for a legacy account', () async {
      expect(
        await needs(
          _userJson(
            email: 'old@guessparty.com',
            metadata: {needsPasswordKey: true},
          ),
        ),
        isFalse,
      );
    });
  });

  group('HomeRemoteDataSourceImpl.getCurrentUser needsPassword', () {
    Future<bool> needs(Map<String, dynamic> user) async {
      final client = await _client(user);
      final source = HomeRemoteDataSourceImpl(
        supabaseClient: client,
        authSessionService: SupabaseAuthSessionService(client),
      );
      return (await source.getCurrentUser()).needsPassword;
    }

    test('follows the flag for a verified real-email account', () async {
      expect(await needs(_userJson(metadata: {needsPasswordKey: true})), true);
      expect(await needs(_userJson()), isFalse);
    });

    test('ignores the flag for a guest and a legacy account', () async {
      expect(
        await needs(
          _userJson(
            email: null,
            anonymous: true,
            metadata: {needsPasswordKey: true},
          ),
        ),
        isFalse,
      );
      expect(
        await needs(
          _userJson(
            email: 'old@guessparty.com',
            metadata: {needsPasswordKey: true},
          ),
        ),
        isFalse,
      );
    });
  });
}
