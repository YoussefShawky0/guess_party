import '../../../../helpers/critical_layout.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/services/interstitial_ad_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/presentation/views/game_over_view.dart';
import 'package:guess_party/features/game/presentation/views/widgets/game_over_remove_ads_line.dart';
import 'package:guess_party/features/room/domain/repositories/room_repository.dart';
import 'package:guess_party/l10n/app_localizations.dart';

import '../../../../helpers/game_ui_helpers.dart';
import '../../../store/fake_store_service.dart';

class _Ads implements InterstitialAdService {
  _Ads({this.hasShownAd = false});

  @override
  bool hasShownAd;
  int shows = 0;
  Completer<void>? gate;

  @override
  Future<void> initialize() async {}

  @override
  void preload() {}

  @override
  Future<void> showAfterGameIfReady() async {
    shows++;
    await gate?.future;
  }
}

const _players = [
  Player(
    id: 'p1',
    roomId: 'r1',
    userId: 'u1',
    username: 'Sam',
    score: 9,
    isHost: true,
  ),
  Player(
    id: 'p2',
    roomId: 'r1',
    userId: 'u2',
    username: 'Ann',
    score: 6,
    isHost: false,
  ),
  Player(
    id: 'p3',
    roomId: 'r1',
    userId: 'u3',
    username: 'Bob',
    score: 3,
    isHost: false,
  ),
];

const _scores = {'p1': 9, 'p2': 6, 'p3': 3, 'p4': 1};

const _fourPlayers = [
  ..._players,
  Player(
    id: 'p4',
    roomId: 'r1',
    userId: 'u4',
    username: 'Zed',
    score: 1,
    isHost: false,
  ),
];

/// Never called: the host layout only needs the buttons to exist.
class _Repo implements RoomRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Run {
  _Run(this.router, this.ads, this.store, this.pushed);

  final GoRouter router;
  final _Ads ads;
  final FakeStoreService? store;
  final List<Object?> pushed;
}

Future<_Run> _pump(
  WidgetTester tester, {
  FakeStoreService? store,
  _Ads? ads,
  Locale locale = const Locale('en'),
  double textScale = 1,
  Size size = const Size(360, 640),
  bool host = false,
  List<Player>? players,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final adService = ads ?? _Ads(hasShownAd: true);
  final pushed = <Object?>[];
  final router = GoRouter(
    initialLocation: '/over',
    routes: [
      GoRoute(
        path: '/over',
        builder: (_, __) => GameOverView(
          players: players ?? (host ? _fourPlayers : _players),
          playerScores: _scores,
          adService: adService,
          storeService: store,
          roomId: host ? 'r1' : null,
          currentUserId: host ? 'u1' : null,
          roomRepository: host ? _Repo() : null,
        ),
      ),
      GoRoute(
        path: AppRoutes.store,
        builder: (context, state) {
          pushed.add(state.extra);
          return Scaffold(
            body: TextButton(
              onPressed: context.pop,
              child: const Text('back from store'),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (_, __) => const Scaffold(body: Text('Home')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MaterialApp.router(
      routerConfig: router,
      theme: AppTheme.darkTheme,
      locale: locale,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: true,
        ),
        child: child!,
      ),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    ),
  );
  await tester.pumpAndSettle();
  return _Run(router, adService, store, pushed);
}

final _line = find.byKey(const Key('game-over-remove-ads'));
final _home = find.byKey(const Key('game-over-home'));

void main() {
  for (final (:size, :scale, :locale) in criticalLayouts) {
    testWidgets('critical layout $size at $scale in ${locale.languageCode}', (
      tester,
    ) async {
      await _pump(
        tester,
        host: true,
        locale: locale,
        textScale: scale,
        size: size,
        players: [
          for (var i = 0; i < 10; i++)
            Player(
              id: 'p$i',
              roomId: 'r1',
              userId: 'u${i + 1}',
              username: wideName,
              score: 0,
              isHost: i == 0,
              isOnline: true,
            ),
        ],
      );
      if (_home.evaluate().isEmpty) {
        await tester.scrollUntilVisible(_home, 300);
      }
      await expectReachableAction(tester, _home, size);
    });
  }

  setUpAll(loadGameFonts);
  setUp(GameOverRemoveAdsLine.resetSession);
  tearDown(GameOverRemoveAdsLine.resetSession);

  testWidgets('shown after an ad, when on offer and not owned', (tester) async {
    await _pump(tester, store: FakeStoreService(availableSnapshot()));
    expect(_line, findsOneWidget);
    expect(find.text('Remove ads'), findsOneWidget);
  });

  testWidgets('never without an ad having shown when the screen opened', (
    tester,
  ) async {
    final ads = _Ads();
    final store = FakeStoreService(availableSnapshot());
    await _pump(tester, store: store, ads: ads);
    expect(_line, findsNothing);

    // The ad this very screen ends with does not count.
    ads.hasShownAd = true;
    store.emit(availableSnapshot(isTestStore: true));
    await tester.pump();
    await tester.pump();
    expect(_line, findsNothing);
  });

  testWidgets('without a store there is no line', (tester) async {
    await _pump(tester);
    expect(_line, findsNothing);
  });

  testWidgets('not when owned, pending or not offered', (tester) async {
    final owned = FakeStoreService(
      availableSnapshot(owned: {StoreProduct.partyPass}),
    );
    await _pump(tester, store: owned);
    expect(_line, findsNothing);

    await _pump(
      tester,
      store: FakeStoreService(
        availableSnapshot(pending: {StoreProduct.removeAds}),
      ),
    );
    expect(_line, findsNothing);

    await _pump(
      tester,
      store: FakeStoreService(
        availableSnapshot(
          offers: {
            StoreProduct.avatarPack01: offerOf(
              StoreProduct.avatarPack01,
              49.99,
            ),
          },
        ),
      ),
    );
    expect(_line, findsNothing);
  });

  testWidgets('goes away by itself once the product is bought', (tester) async {
    final store = FakeStoreService(availableSnapshot());
    await _pump(tester, store: store);
    expect(_line, findsOneWidget);

    store.emit(availableSnapshot(owned: {StoreProduct.removeAds}));
    await tester.pump();
    expect(_line, findsNothing);
  });

  testWidgets('opens the store, and Game Over is as it was on return', (
    tester,
  ) async {
    final run = await _pump(
      tester,
      store: FakeStoreService(availableSnapshot()),
    );
    await tester.tap(find.byKey(const Key('game-over-remove-ads-open')));
    await tester.pumpAndSettle();
    expect(find.text('back from store'), findsOneWidget);
    expect(run.pushed, [StoreSource.gameOver]);
    expect(run.ads.shows, 0, reason: 'opening the store is not leaving');

    await tester.tap(find.text('back from store'));
    await tester.pumpAndSettle();
    expect(find.text('Sam'), findsOneWidget);
    expect(find.text('Game Over'), findsOneWidget);
    expect(_line, findsOneWidget);
    expect(_home, findsOneWidget);
  });

  testWidgets('dismissed means hidden for the rest of the session', (
    tester,
  ) async {
    await _pump(tester, store: FakeStoreService(availableSnapshot()));
    await tester.tap(find.byKey(const Key('game-over-remove-ads-hide')));
    await tester.pump();
    expect(_line, findsNothing);

    // The next Game Over of the same session.
    await _pump(tester, store: FakeStoreService(availableSnapshot()));
    expect(_line, findsNothing);

    // A new app session.
    GameOverRemoveAdsLine.resetSession();
    await _pump(tester, store: FakeStoreService(availableSnapshot()));
    expect(_line, findsOneWidget);
  });

  testWidgets('leaving still waits for the ad once, and the line stays out of '
      'its way', (tester) async {
    final ads = _Ads(hasShownAd: true)..gate = Completer<void>();
    final run = await _pump(
      tester,
      store: FakeStoreService(availableSnapshot()),
      ads: ads,
    );
    await tester.tap(_home);
    await tester.pump();
    expect(ads.shows, 1);

    // While the ad is up and we are leaving, the line does nothing.
    await tester.tap(find.byKey(const Key('game-over-remove-ads-open')));
    await tester.pump();
    expect(run.pushed, isEmpty);
    expect(find.text('Home'), findsNothing);

    ads.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
    expect(ads.shows, 1);
  });

  testWidgets('the main button stays on a 360x640 screen with the line', (
    tester,
  ) async {
    await _pump(tester);
    final without = tester.getRect(_home);
    expect(_line, findsNothing);

    await _pump(tester, store: FakeStoreService(availableSnapshot()));
    final withLine = tester.getRect(_home);
    expect(_line, findsOneWidget);

    expect(without.bottom, lessThanOrEqualTo(640));
    expect(
      withLine.bottom,
      lessThanOrEqualTo(640),
      reason: 'the line must not push Back to home off the screen',
    );
  });

  for (final locale in ['en', 'ar']) {
    // With a host the screen is already taller than 360x640 (podium, Play
    // again, Back to home), so it scrolls, with or without the line. The line
    // may add one compact row, and both buttons must stay reachable.
    testWidgets('host: the line adds one compact row only ($locale)', (
      tester,
    ) async {
      final play = find.byKey(const Key('game-over-play-again'));
      double extent() => tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .maxScrollExtent;

      Future<void> toEnd() async {
        await tester.drag(
          find.byType(Scrollable).first,
          const Offset(0, -3000),
        );
        await tester.pump();
      }

      await _pump(tester, host: true, locale: Locale(locale));
      await toEnd();
      final extentBefore = extent();
      final overflowBefore = tester.takeException()?.toString();

      await _pump(
        tester,
        host: true,
        locale: Locale(locale),
        store: FakeStoreService(availableSnapshot()),
      );
      await toEnd();
      expect(_line, findsOneWidget);
      expect(extent() - extentBefore, inInclusiveRange(0, 56));
      expect(tester.takeException()?.toString(), overflowBefore);

      // Scrolled to the end, both main buttons and the line are on screen.
      for (final finder in [play, _home, _line]) {
        final rect = tester.getRect(finder);
        expect(rect.top, greaterThanOrEqualTo(0));
        expect(rect.bottom, lessThanOrEqualTo(640));
      }
    });

    testWidgets('no host: the one main button stays on 360x640 ($locale)', (
      tester,
    ) async {
      await _pump(tester, locale: Locale(locale));
      final without = tester.getRect(_home);
      await _pump(
        tester,
        locale: Locale(locale),
        store: FakeStoreService(availableSnapshot()),
      );
      expect(_line, findsOneWidget);
      expect(tester.getRect(_home).bottom, lessThanOrEqualTo(640));
      expect(without.bottom, lessThanOrEqualTo(640));
      expect(tester.takeException(), isNull);
    });
  }

  // Game Over itself already overflows its podium by 18 px at 320x640 with
  // text 1.3 (before this change, reported separately). The line must not add
  // to it, and must not add an overflow of its own.
  for (final locale in ['en', 'ar']) {
    testWidgets('the line adds no overflow at 320x640 text 1.3 ($locale)', (
      tester,
    ) async {
      await _pump(
        tester,
        locale: Locale(locale),
        textScale: 1.3,
        size: const Size(320, 640),
      );
      final baseline = tester.takeException()?.toString();

      await _pump(
        tester,
        store: FakeStoreService(availableSnapshot()),
        locale: Locale(locale),
        textScale: 1.3,
        size: const Size(320, 640),
      );
      expect(_line, findsOneWidget);
      expect(tester.takeException()?.toString(), baseline);
      // Taller than the screen here, as without the line: scroll to reach it.
      await tester.ensureVisible(_home);
      await tester.pump();
      expect(tester.getRect(_home).bottom, lessThanOrEqualTo(640));
      expect(tester.takeException(), isNull);
    });
  }
}
