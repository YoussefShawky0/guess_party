import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/router/gate_redirect.dart';
import 'package:guess_party/core/services/terms_service.dart';
import 'package:guess_party/features/room/domain/entities/rematch_seed.dart';

import '../../helpers/app_version_fakes.dart';
import '../../helpers/terms_fakes.dart';

const _seed = RematchSeed(
  previousRoomId: 'old',
  gameMode: 'online',
  category: 'animals',
  maxRounds: 3,
  maxPlayers: 6,
  roundDuration: 60,
);

void main() {
  late FakeAppVersionService version;
  late FakeTermsService terms;
  late GoRouter router;

  /// How often the router asked its redirects.
  late int checks;

  setUp(() {
    version = FakeAppVersionService();
    terms = FakeTermsService(TermsStatus.accepted);
  });

  /// The app's paths with the app's gate, on pages that print where they are.
  Future<void> start(WidgetTester tester, {String initial = '/home'}) async {
    final gate = GateRedirect(version, terms);
    final refresh = VersionRefresh(version, gate);
    addTearDown(refresh.dispose);
    checks = 0;
    router = refresh.router = GoRouter(
      initialLocation: initial,
      refreshListenable: Listenable.merge([terms, refresh]),
      redirect: (context, state) {
        checks++;
        return gate(state);
      },
      routes: [
        for (final path in [
          AppRoutes.splash,
          AppRoutes.terms,
          AppRoutes.rules,
          AppRoutes.resetPassword,
          AppRoutes.updateRequired,
          AppRoutes.auth,
          AppRoutes.login,
          AppRoutes.accountUpgrade,
          AppRoutes.settings,
          AppRoutes.store,
          AppRoutes.friendHistoryTemplate,
          AppRoutes.friendAlbumTemplate,
          AppRoutes.cupTemplate,
          AppRoutes.home,
          AppRoutes.joinRoom,
          AppRoutes.createRoom,
          AppRoutes.roomWaitingTemplate,
          AppRoutes.roomCountdownTemplate,
          AppRoutes.roomRoleRevealTemplate,
          AppRoutes.roomGameTemplate,
          AppRoutes.roomLocalGameTemplate,
          AppRoutes.roomGameOverTemplate,
        ])
          GoRoute(
            path: path,
            builder: (context, state) => Text(state.uri.toString()),
          ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
  }

  String where() => router.routerDelegate.currentConfiguration.uri.toString();

  Future<void> go(WidgetTester tester, String location, {Object? extra}) async {
    router.go(location, extra: extra);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  String update([String? from]) => from == null
      ? AppRoutes.updateRequired
      : Uri(
          path: AppRoutes.updateRequired,
          queryParameters: {'from': from},
        ).toString();

  group('an up to date app', () {
    testWidgets('goes everywhere and never sees the update page', (
      tester,
    ) async {
      await start(tester);
      await go(tester, AppRoutes.joinRoom);
      expect(where(), AppRoutes.joinRoom);
      await go(tester, AppRoutes.updateRequired);
      expect(where(), AppRoutes.splash);
    });

    testWidgets('the update page goes back to the wanted page', (tester) async {
      await start(tester);
      await go(tester, update('/join-room?code=123'));
      expect(where(), '/join-room?code=123');
    });
  });

  group('a too old app', () {
    setUp(() => version.updateRequired = true);

    for (final path in [
      AppRoutes.splash,
      AppRoutes.home,
      AppRoutes.auth,
      AppRoutes.login,
      AppRoutes.accountUpgrade,
      AppRoutes.settings,
      AppRoutes.store,
      '/friends/u1/history',
      '/album/u1',
      '/cups/c1',
      AppRoutes.joinRoom,
      AppRoutes.createRoom,
      AppRoutes.terms,
    ]) {
      testWidgets('$path goes to the update page', (tester) async {
        await start(tester, initial: AppRoutes.resetPassword);
        await go(tester, path);
        expect(
          where(),
          path == AppRoutes.splash || path == AppRoutes.terms
              ? AppRoutes.updateRequired
              : update(path),
        );
      });
    }

    testWidgets('the wanted page keeps its query in from', (tester) async {
      await start(tester, initial: AppRoutes.resetPassword);
      await go(tester, '/join-room?code=123&x=1');
      expect(where(), update('/join-room?code=123&x=1'));
      expect(
        Uri.parse(where()).queryParameters['from'],
        '/join-room?code=123&x=1',
      );
    });

    testWidgets('reset-password and the rules stay free', (tester) async {
      await start(tester, initial: AppRoutes.resetPassword);
      expect(where(), AppRoutes.resetPassword);
      await go(tester, AppRoutes.rules);
      expect(where(), AppRoutes.rules);
    });

    for (final path in [
      '/room/r1/waiting',
      '/room/r1/countdown',
      '/room/r1/role-reveal',
      '/room/r1/game',
      '/room/r1/local-game',
      '/room/r1/game-over',
    ]) {
      testWidgets('$path is never interrupted', (tester) async {
        await start(tester, initial: path);
        expect(where(), path);
        final before = checks;
        version.updateRequired = false;
        version.updateRequired = true;
        await tester.pumpAndSettle();
        expect(where(), path);
        // Not even asked: the game page's own redirect must not run again.
        expect(checks, before);
      });
    }

    testWidgets('the rematch host keeps the create-room page', (tester) async {
      await start(tester, initial: '/room/r1/game-over');
      await go(tester, AppRoutes.createRoom, extra: _seed);
      expect(where(), AppRoutes.createRoom);
      version.updateRequired = false;
      version.updateRequired = true;
      await tester.pumpAndSettle();
      expect(where(), AppRoutes.createRoom);
    });

    testWidgets('a rematch host reached with the gate open stays when it '
        'closes', (tester) async {
      version.updateRequired = false;
      await start(tester, initial: '/room/r1/game-over');
      await go(tester, AppRoutes.createRoom, extra: _seed);
      version.updateRequired = true;
      await tester.pumpAndSettle();
      expect(where(), AppRoutes.createRoom);
    });

    testWidgets('leaving the rematch page forgets it', (tester) async {
      await start(tester, initial: '/room/r1/game-over');
      await go(tester, AppRoutes.createRoom, extra: _seed);
      await go(tester, AppRoutes.home);
      expect(where(), update(AppRoutes.home));
      await go(tester, AppRoutes.createRoom);
      expect(where(), update(AppRoutes.createRoom));
    });

    testWidgets('playing the rematch forgets it too', (tester) async {
      await start(tester, initial: '/room/r1/game-over');
      await go(tester, AppRoutes.createRoom, extra: _seed);
      await go(tester, '/room/r2/waiting');
      await go(tester, AppRoutes.createRoom);
      expect(where(), update(AppRoutes.createRoom));
    });

    testWidgets('create-room without a rematch is not a game page', (
      tester,
    ) async {
      await start(tester, initial: AppRoutes.resetPassword);
      await go(tester, AppRoutes.createRoom);
      expect(where(), update(AppRoutes.createRoom));
    });

    testWidgets('the next page after the game is gated', (tester) async {
      await start(tester, initial: '/room/r1/game-over');
      await go(tester, AppRoutes.home);
      expect(where(), update(AppRoutes.home));
    });

    testWidgets('closing the gate on a page sends it to the update page', (
      tester,
    ) async {
      version.updateRequired = false;
      await start(tester);
      version.updateRequired = true;
      await tester.pumpAndSettle();
      expect(where(), update(AppRoutes.home));
    });

    testWidgets('opening the gate leaves for the wanted page', (tester) async {
      await start(tester, initial: AppRoutes.resetPassword);
      await go(tester, '/join-room?code=123');
      version.updateRequired = false;
      await tester.pumpAndSettle();
      expect(where(), '/join-room?code=123');
    });

    testWidgets('opening the gate with nothing wanted goes to the splash', (
      tester,
    ) async {
      await start(tester, initial: AppRoutes.resetPassword);
      await go(tester, AppRoutes.updateRequired);
      version.updateRequired = false;
      await tester.pumpAndSettle();
      expect(where(), AppRoutes.splash);
    });

    testWidgets('a gate page is never a return target', (tester) async {
      await start(tester, initial: AppRoutes.resetPassword);
      for (final from in [
        AppRoutes.updateRequired,
        '/terms?from=/home',
        '//evil.example',
        'https://evil.example',
      ]) {
        await go(tester, update(from));
        expect(Uri.parse(where()).path, AppRoutes.updateRequired);
        version.updateRequired = false;
        await tester.pumpAndSettle();
        expect(where(), AppRoutes.splash);
        version.updateRequired = true;
        await tester.pumpAndSettle();
      }
    });
  });

  group('the update gate and the rules gate together', () {
    setUp(() {
      version.updateRequired = true;
      terms.status = TermsStatus.needed;
    });

    testWidgets('the update page comes first, the rules after it', (
      tester,
    ) async {
      await start(tester, initial: AppRoutes.resetPassword);
      await go(tester, '/join-room?code=123');
      expect(where(), update('/join-room?code=123'));

      version.updateRequired = false;
      await tester.pumpAndSettle();
      expect(
        where(),
        Uri(
          path: AppRoutes.terms,
          queryParameters: {'from': '/join-room?code=123'},
        ).toString(),
      );
      terms.status = TermsStatus.accepted;
      await tester.pumpAndSettle();
      expect(where(), '/join-room?code=123');
    });

    testWidgets('the splash goes to the update page, not to the rules', (
      tester,
    ) async {
      await start(tester, initial: AppRoutes.resetPassword);
      await go(tester, AppRoutes.splash);
      expect(where(), AppRoutes.updateRequired);
    });

    testWidgets('a game in progress still follows the rules gate only', (
      tester,
    ) async {
      terms.status = TermsStatus.accepted;
      await start(tester, initial: '/room/r1/game');
      expect(where(), '/room/r1/game');
    });
  });
}
