import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/data/stored_terms_service.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/router/terms_redirect.dart';
import 'package:guess_party/core/services/terms_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/terms_fakes.dart';

void main() {
  late FakeUsers users;
  late FakeTermsRemote remote;
  late StoredTermsService terms;
  late GoRouter router;
  late List<String> built;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    users = FakeUsers();
    remote = FakeTermsRemote(users);
    built = [];
  });

  /// The app's paths with the app's gate, on pages that only print where
  /// they are.
  Future<void> start(WidgetTester tester, {String initial = '/'}) async {
    terms = StoredTermsService(
      preferences: await SharedPreferences.getInstance(),
      users: users,
      remote: remote,
    );
    addTearDown(terms.dispose);
    router = GoRouter(
      initialLocation: initial,
      refreshListenable: terms,
      redirect: (context, state) => termsRedirect(terms, state),
      routes: [
        for (final path in [
          AppRoutes.splash,
          AppRoutes.terms,
          AppRoutes.rules,
          AppRoutes.resetPassword,
          AppRoutes.auth,
          AppRoutes.login,
          AppRoutes.home,
          AppRoutes.roomGameTemplate,
        ])
          GoRoute(
            path: path,
            builder: (context, state) {
              built.add(path);
              return Text(state.uri.toString());
            },
          ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
  }

  Uri where() => router.routerDelegate.currentConfiguration.uri;

  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(() => pumpEventQueue());
    await tester.pumpAndSettle();
  }

  group('a new player', () {
    testWidgets('sees the rules before the name page, then goes on', (
      tester,
    ) async {
      await start(tester);
      router.go(AppRoutes.auth);
      await tester.pumpAndSettle();

      expect(where().path, AppRoutes.terms);
      expect(where().queryParameters['from'], AppRoutes.auth);

      await terms.accept();
      await tester.pumpAndSettle();

      expect(where().toString(), AppRoutes.auth);
    });

    testWidgets('login comes after the rules too', (tester) async {
      await start(tester);
      router.go(AppRoutes.login);
      await tester.pumpAndSettle();

      expect(where().path, AppRoutes.terms);
      await terms.accept();
      await tester.pumpAndSettle();
      expect(where().path, AppRoutes.login);
    });

    testWidgets('a room link keeps its path and query', (tester) async {
      await start(tester, initial: '/room/42/game?code=AB%2012&x=1');

      expect(where().path, AppRoutes.terms);

      await terms.accept();
      await tester.pumpAndSettle();

      expect(where().path, '/room/42/game');
      expect(where().queryParameters, {'code': 'AB 12', 'x': '1'});
    });

    testWidgets('the session-ended reason survives', (tester) async {
      await start(tester);
      router.go('${AppRoutes.auth}?reason=session-ended');
      await tester.pumpAndSettle();
      expect(where().path, AppRoutes.terms);

      await terms.accept();
      await tester.pumpAndSettle();

      expect(where().toString(), '/auth?reason=session-ended');
    });

    testWidgets('the reset-password page and the full rules stay free', (
      tester,
    ) async {
      await start(tester, initial: AppRoutes.resetPassword);
      expect(where().path, AppRoutes.resetPassword);

      router.go(AppRoutes.rules);
      await tester.pumpAndSettle();
      expect(where().path, AppRoutes.rules);
      expect(built, isNot(contains(AppRoutes.terms)));
    });

    testWidgets('a recovery session works even before agreeing', (
      tester,
    ) async {
      await start(tester);
      users.signIn('recovering');
      router.go(AppRoutes.resetPassword);
      await settle(tester);

      expect(where().path, AppRoutes.resetPassword);
    });

    testWidgets('the splash waits, then the rules page opens', (tester) async {
      await start(tester);
      expect(where().path, AppRoutes.splash);

      router.go(AppRoutes.home);
      await tester.pumpAndSettle();

      expect(where().path, AppRoutes.terms);
      expect(where().queryParameters['from'], AppRoutes.home);
    });

    testWidgets('a made-up destination cannot leave the app', (tester) async {
      await start(tester, initial: '/terms?from=//elsewhere.example');
      await terms.accept();
      await tester.pumpAndSettle();
      expect(where().path, AppRoutes.splash);

      router.go('/terms?from=/terms');
      await tester.pumpAndSettle();
      expect(where().path, AppRoutes.splash);
    });
  });

  group('an existing player', () {
    testWidgets('waits on the splash while the server is asked', (
      tester,
    ) async {
      users.id = 'a';
      remote.hold = Completer<int>();
      await start(tester, initial: AppRoutes.home);

      expect(where().path, AppRoutes.splash);
      expect(where().queryParameters['from'], AppRoutes.home);

      remote.hold!.complete(currentTermsVersion);
      await settle(tester);

      expect(where().toString(), AppRoutes.home);
      expect(built, isNot(contains(AppRoutes.terms)));
    });

    testWidgets('sees the rules once when the server has no record', (
      tester,
    ) async {
      users.id = 'a';
      await start(tester, initial: '/room/7/game?x=1');
      await settle(tester);

      expect(where().path, AppRoutes.terms);
      await terms.accept();
      await tester.pumpAndSettle();
      expect(where().toString(), '/room/7/game?x=1');
    });

    testWidgets('a deep link survives the wait on the splash', (tester) async {
      users.id = 'a';
      remote.hold = Completer<int>();
      await start(tester, initial: '/room/7/game?x=1');

      // A repeated session event while waiting changes nothing.
      users.signIn('a');
      await tester.pumpAndSettle();
      expect(where().path, AppRoutes.splash);
      expect(where().queryParameters['from'], '/room/7/game?x=1');

      remote.hold!.complete(0);
      await settle(tester);
      expect(where().path, AppRoutes.terms);

      await terms.accept();
      await tester.pumpAndSettle();
      expect(where().toString(), '/room/7/game?x=1');
    });

    testWidgets('a known account goes straight in', (tester) async {
      SharedPreferences.setMockInitialValues({
        'terms.accepted.a': currentTermsVersion,
      });
      users.id = 'a';
      await start(tester, initial: AppRoutes.home);

      expect(where().toString(), AppRoutes.home);
      expect(remote.fetches, 0);
    });

    testWidgets('a game on screen is never interrupted', (tester) async {
      SharedPreferences.setMockInitialValues({
        'terms.accepted.a': currentTermsVersion,
      });
      users.id = 'a';
      await start(tester, initial: '/room/7/game');
      expect(where().path, '/room/7/game');

      users.signIn('a');
      remote.version = 0;
      await settle(tester);

      expect(where().path, '/room/7/game');
      expect(remote.fetches, 0);
    });
  });

  group('accounts on one phone', () {
    testWidgets('signing out brings the rules once more, then the next account '
        'signs in on the name page', (tester) async {
      users.id = 'a';
      remote.version = currentTermsVersion;
      await start(tester, initial: AppRoutes.home);
      await settle(tester);
      expect(where().path, AppRoutes.home);

      users.signIn(null);
      router.go(AppRoutes.auth);
      await settle(tester);
      expect(where().path, AppRoutes.terms);

      await terms.accept();
      await settle(tester);
      expect(where().toString(), AppRoutes.auth);

      // No navigation of the test after this: the name page goes on by itself.
      remote.version = 0;
      remote.fetches = 0;
      users.signIn('b');
      await settle(tester);
      expect(where().toString(), AppRoutes.auth);
      expect(remote.fetches, 0);
      expect(remote.accepts, [(user: 'b', version: currentTermsVersion)]);

      router.go(AppRoutes.home);
      await settle(tester);
      expect(where().toString(), AppRoutes.home);
    });

    testWidgets('a session that ends mid-game does not cover the game', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'terms.accepted.a': currentTermsVersion,
      });
      users.id = 'a';
      await start(tester, initial: '/room/7/game');

      users.signIn(null);
      await settle(tester);

      expect(where().path, '/room/7/game');
    });
  });
}
