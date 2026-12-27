import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/data/stored_terms_service.dart';
import 'package:guess_party/core/services/terms_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../helpers/terms_fakes.dart';

void main() {
  late FakeUsers users;
  late FakeTermsRemote remote;
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    users = FakeUsers();
    remote = FakeTermsRemote(users);
  });

  StoredTermsService create({Duration? askTimeout}) => StoredTermsService(
    preferences: prefs,
    users: users,
    remote: remote,
    askTimeout: askTimeout ?? const Duration(seconds: 3),
  );

  Future<StoredTermsService> started({Duration? askTimeout}) async {
    final service = create(askTimeout: askTimeout);
    addTearDown(service.dispose);
    await pumpEventQueue();
    return service;
  }

  group('nobody is signed in', () {
    test('a new phone needs the rules, and agreeing is kept', () async {
      final service = await started();
      expect(service.status, TermsStatus.needed);

      await service.accept();

      expect(service.status, TermsStatus.accepted);
      expect(remote.accepts, isEmpty);
      await pumpEventQueue();
      final restarted = await started();
      expect(restarted.status, TermsStatus.accepted);
    });

    test('an acceptance belongs to the next account, once', () async {
      final service = await started();
      await service.accept();

      // The router asks before the auth stream has said anything.
      users.switchQuietly('b');
      expect(service.status, TermsStatus.accepted);
      await pumpEventQueue();
      expect(remote.accepts, [(user: 'b', version: currentTermsVersion)]);
      expect(remote.fetches, 0);

      users.signIn(null);
      users.signIn('c');
      expect(service.status, TermsStatus.checking);
      await pumpEventQueue();
      expect(remote.accepts, hasLength(1));
      expect(prefs.getInt('terms.accepted.c'), isNull);
      expect(prefs.getInt('terms.pre_sign_in'), isNull);
    });

    test(
      'after signing out the rules come once more, before signing in',
      () async {
        users.id = 'a';
        remote.version = currentTermsVersion;
        final service = await started();
        expect(service.status, TermsStatus.accepted);

        users.signIn(null);
        expect(service.status, TermsStatus.needed);

        await service.accept();
        users.signIn('b');

        expect(service.status, TermsStatus.accepted);
        expect(remote.fetches, 1, reason: 'only the first start asked');
      },
    );
  });
  group('an account is signed in', () {
    test('another account on the same phone is not covered', () async {
      users.id = 'a';
      remote.version = currentTermsVersion;
      final service = await started();
      expect(service.status, TermsStatus.accepted);

      remote.version = 0;
      users.signIn('b');
      expect(service.status, TermsStatus.checking);
      await pumpEventQueue();
      expect(service.status, TermsStatus.needed);
    });

    test('the server already knows: skip the page and remember', () async {
      users.id = 'a';
      remote.version = currentTermsVersion;
      final service = create();
      addTearDown(service.dispose);

      expect(service.status, TermsStatus.checking);
      await pumpEventQueue();
      expect(service.status, TermsStatus.accepted);
      expect(remote.accepts, isEmpty);

      final restarted = await started();
      expect(restarted.status, TermsStatus.accepted);
      expect(remote.fetches, 1);
    });

    test('a server that has no record means the page comes up', () async {
      users.id = 'a';
      final service = await started();
      expect(service.status, TermsStatus.needed);
    });

    test('a record of an older version does not count', () async {
      SharedPreferences.setMockInitialValues({
        'terms.accepted.a': currentTermsVersion - 1,
      });
      prefs = await SharedPreferences.getInstance();
      users.id = 'a';
      final service = create();
      addTearDown(service.dispose);

      expect(service.status, TermsStatus.checking);
      await pumpEventQueue();
      expect(service.status, TermsStatus.needed);
    });

    for (final (name, setUpRemote) in <(String, void Function())>[
      (
        'a missing function',
        () => remote.failure = const PostgrestException(
          message: 'function not found',
          code: 'PGRST202',
        ),
      ),
      ('no network', () => remote.failure = Exception('offline')),
    ]) {
      test('$name never blocks: the page comes up, agreeing works', () async {
        users.id = 'a';
        setUpRemote();
        final service = await started();
        expect(service.status, TermsStatus.needed);

        await service.accept();

        expect(service.status, TermsStatus.accepted);
        expect(prefs.getInt('terms.accepted.a'), currentTermsVersion);
        expect(prefs.getInt('terms.sent.a'), isNull);
      });
    }

    test('a server that does not answer is not waited for', () async {
      users.id = 'a';
      remote.hold = Completer<int>();
      final service = create(askTimeout: const Duration(milliseconds: 20));
      addTearDown(service.dispose);
      expect(service.status, TermsStatus.checking);

      await Future<void>.delayed(const Duration(milliseconds: 60));

      expect(service.status, TermsStatus.needed);
    });

    test('agreeing is sent to the server', () async {
      users.id = 'a';
      final service = await started();

      await service.accept();

      expect(remote.accepts, [(user: 'a', version: currentTermsVersion)]);
      expect(prefs.getInt('terms.sent.a'), currentTermsVersion);
    });

    test('a failed send is repeated at the next start', () async {
      users.id = 'a';
      remote.failure = Exception('offline');
      final service = await started();
      await service.accept();
      expect(remote.accepts, hasLength(1));

      remote.failure = null;
      final restarted = await started();

      expect(restarted.status, TermsStatus.accepted);
      expect(remote.accepts, hasLength(2));
      expect(prefs.getInt('terms.sent.a'), currentTermsVersion);

      await started();
      expect(remote.accepts, hasLength(2), reason: 'sent once it got there');
    });

    test('an acceptance is sent only while its own account is in', () async {
      users.id = 'a';
      remote.failure = Exception('offline');
      final service = await started();
      await service.accept();
      remote.failure = null;
      remote.accepts.clear();

      users.signIn('b');
      await pumpEventQueue();
      expect(remote.accepts.where((call) => call.user == 'a'), isEmpty);

      users.signIn('a');
      await pumpEventQueue();
      expect(remote.accepts, [(user: 'a', version: currentTermsVersion)]);
    });
  });

  group('the router is told', () {
    test('when the answer comes and when the account changes', () async {
      users.id = 'a';
      remote.version = currentTermsVersion;
      final service = create();
      addTearDown(service.dispose);
      var calls = 0;
      service.addListener(() => calls++);

      await pumpEventQueue();
      expect(calls, 1);

      users.signIn('b');
      await pumpEventQueue();
      expect(calls, greaterThan(1));
    });

    test('a running game is not touched by a repeated session', () async {
      users.id = 'a';
      remote.version = currentTermsVersion;
      final service = await started();
      users.signIn('a');
      await pumpEventQueue();

      expect(service.status, TermsStatus.accepted);
      expect(remote.fetches, 1);
    });
  });

  test('broken preferences still let the player go on', () async {
    final service = StoredTermsService(
      preferences: null,
      users: users,
      remote: remote,
    );
    addTearDown(service.dispose);

    await service.accept();

    expect(service.status, TermsStatus.accepted);
  });
}
