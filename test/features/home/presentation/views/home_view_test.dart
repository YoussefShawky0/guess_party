import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/config/app_config.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/home/domain/entities/user_info.dart';
import 'package:guess_party/features/home/presentation/cubit/home_cubit.dart';
import 'package:guess_party/features/home/presentation/views/home_view.dart';
import 'package:guess_party/features/home/presentation/views/profile_view.dart';
import 'package:guess_party/features/home/presentation/views/widgets/home_action_buttons.dart';
import 'package:guess_party/features/home/presentation/views/widgets/home_now/home_now_card.dart';
import 'package:guess_party/features/stats/domain/badge_summary.dart';
import 'package:guess_party/features/stats/domain/entities/player_stats.dart';
import 'package:guess_party/features/stats/domain/repositories/stats_repository.dart';
import 'package:guess_party/features/stats/presentation/cubit/badge_summary_cubit.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/shared/design/crew_scene.dart';
import 'package:guess_party/shared/design/game_button.dart';

import '../../../../helpers/game_ui_helpers.dart';
import '../../../../helpers/home_shell_harness.dart';
import '../../../../helpers/stats_fakes.dart';
import '../../../friends/views/friends_view_fakes.dart';

const _config = AppConfig(
  environment: AppEnvironment.development,
  distribution: AppDistribution.internal,
  supabaseUrl: 'https://example.supabase.co',
  supabasePublishableKey: 'sb_publishable_test',
  sentryDsn: null,
  sentryTracesSampleRate: 0,
  sentryRelease: null,
  sentryDist: null,
);

const _played = BadgeSummary(unlocked: 2, total: 6, gamesPlayed: 5);
const _nonePlayed = BadgeSummary(unlocked: 0, total: 6, gamesPlayed: 0);
const _threeBadges = PlayerStats(
  gamesPlayed: 10,
  gamesWon: 10,
  roundsPlayed: 30,
  roundsAsImposter: 3,
  imposterEscapes: 1,
  correctVotes: 4,
);

Finder _key(String key) => find.byKey(Key(key));

Future<GoRouter> _pump(
  WidgetTester tester, {
  UserInfo user = fullUser,
  StatsRepository? stats,
  FakeBadgeSummaryStore? store,
  Locale locale = const Locale('en'),
  bool light = false,
  double textScale = 1,
  Size size = const Size(360, 640),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 24, bottom: 16);
  tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 16);
  addTearDown(tester.view.reset);

  final home = HomeCubit(repository: FakeHomeRepository(user));
  final badges = BadgeSummaryCubit(
    repository: stats ?? FakeStatsRepository(statsFailure),
    store: store ?? FakeBadgeSummaryStore(),
    userId: user.id,
  );
  final router = testHomeShell(
    home: home,
    badges: badges,
    ownsCubits: true,
    tabs: {
      AppRoutes.home: const HomeView(config: _config),
      AppRoutes.profile: const ProfileView(),
    },
    pages: [
      for (final path in [
        AppRoutes.stats,
        AppRoutes.settings,
        AppRoutes.createRoom,
        AppRoutes.joinRoom,
        AppRoutes.cupTemplate,
        AppRoutes.roomWaitingTemplate,
      ])
        GoRoute(
          path: path,
          builder: (_, state) => Scaffold(body: Text(state.uri.path)),
        ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    routerApp(
      router,
      locale: locale,
      textScale: textScale,
      theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
    ),
  );
  await _settle(tester);
  return router;
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 3));
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  setUpAll(loadGameFonts);

  testWidgets('hero starts behind the status bar and both actions fit', (
    tester,
  ) async {
    await _pump(tester);
    final hero = find.byType(CrewScene);
    expect(tester.getTopLeft(hero), Offset.zero);
    expect(tester.widget<CrewScene>(hero).topInset, 24);
    // The picture fills Home down to the tab bar.
    expect(
      tester.getBottomLeft(hero).dy,
      tester.getTopLeft(_key('home-tab-bar')).dy,
    );
    final buttons = find.byType(GameButton);
    expect(buttons, findsNWidgets(2));
    expect(find.text('Open a room').hitTestable(), findsOneWidget);
    expect(find.text('Enter a code').hitTestable(), findsOneWidget);
    expect(_key('home-guest-banner'), findsNothing);
    expect(_key('home-settings-button').hitTestable(), findsOneWidget);
    expect(tester.getSize(_key('home-settings-button')), const Size.square(48));
  });

  testWidgets('buttons and settings push pages over the bar', (tester) async {
    final router = await _pump(tester);
    for (final (finder, path) in [
      (find.text('Open a room'), AppRoutes.createRoom),
      (find.text('Enter a code'), AppRoutes.joinRoom),
      (_key('home-settings-button'), AppRoutes.settings),
    ]) {
      await tester.tap(finder);
      await _settle(tester);
      expect(find.text(path), findsOneWidget);
      expect(_key('home-tab-bar'), findsNothing);
      router.pop();
      await _settle(tester);
    }
  });

  testWidgets('How to Play opens a full page from Home', (tester) async {
    await _pump(tester);
    await tester.tap(find.byKey(const Key('home-how-to-play-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final play = find.text('Let’s play');
    expect(play, findsOneWidget);
    expect(ModalRoute.of(tester.element(play)), isA<MaterialPageRoute<void>>());

    await tester.tap(play);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('home-how-to-play-button')), findsOneWidget);
  });

  testWidgets('the card callbacks open Arena, a cup and a waiting room', (
    tester,
  ) async {
    final router = await _pump(tester);
    HomeNowCard card() => tester.widget(find.byType(HomeNowCard));
    card().onOpenArena();
    await _settle(tester);
    expect(find.text('tab:${AppRoutes.arena}'), findsOneWidget);
    expect(_key('home-tab-bar'), findsOneWidget);

    router.go(AppRoutes.home);
    await _settle(tester);
    card().onOpenCup('cup-id');
    await _settle(tester);
    expect(find.text(AppRoutes.cup('cup-id')), findsOneWidget);
    expect(_key('home-tab-bar'), findsNothing);
    router.pop();
    await _settle(tester);

    card().onJoined('joined-room');
    await _settle(tester);
    expect(find.text(AppRoutes.roomWaiting('joined-room')), findsOneWidget);
    expect(_key('home-tab-bar'), findsNothing);
    expect(router.canPop(), isFalse);
  });

  testWidgets(
    'a card arriving above the buttons leaves their positions fixed',
    (tester) async {
      final card = ValueNotifier(false);
      addTearDown(card.dispose);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Column(
              children: [
                const Spacer(),
                HomeActionButtons(
                  card: ValueListenableBuilder<bool>(
                    valueListenable: card,
                    builder: (_, visible, _) => visible
                        ? const SizedBox(key: Key('test-now-card'), height: 80)
                        : const SizedBox.shrink(),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      final buttons = find.byType(GameButton);
      final open = tester.getRect(buttons.at(0));
      final join = tester.getRect(buttons.at(1));
      card.value = true;
      await tester.pump();
      expect(tester.getRect(buttons.at(0)), open);
      expect(tester.getRect(buttons.at(1)), join);
      expect(
        tester.getBottomLeft(_key('test-now-card')).dy,
        lessThan(open.top),
      );
    },
  );

  testWidgets('Me shows the cached badge count, then the fresh count', (
    tester,
  ) async {
    final gate = GateStatsRepository();
    final semantics = tester.ensureSemantics();
    await _pump(
      tester,
      size: const Size(800, 1600),
      stats: gate,
      store: FakeBadgeSummaryStore(initial: {'u1': _played}),
    );
    await tester.tap(_key('home-profile-chip'));
    await _settle(tester);
    expect(find.text('2/6'), findsOneWidget);
    expect(find.text('3/6'), findsNothing);
    gate.completer.complete(const Right(_threeBadges));
    await _settle(tester);
    expect(find.text('3/6'), findsOneWidget);
    expect(find.bySemanticsLabel('3 of 6 badges'), findsOneWidget);
    semantics.dispose();
    expect(find.byType(BackButton), findsNothing);
    await tester.tap(_key('profile-stats'));
    await _settle(tester);
    expect(find.text(AppRoutes.stats), findsOneWidget);
  });

  for (final (user, summary, dot) in [
    (guestUser, _played, true),
    (needsPasswordUser, _played, true),
    (fullUser, _played, false),
    (guestUser, _nonePlayed, false),
    (guestUser, null, false),
  ]) {
    testWidgets(
      'Me dot for ${user.email}/${user.needsPassword}/${summary?.gamesPlayed}',
      (tester) async {
        await _pump(
          tester,
          user: user,
          store: FakeBadgeSummaryStore(
            initial: {if (summary != null) user.id: summary},
          ),
        );
        expect(_key('player-avatar-dot'), dot ? findsOneWidget : findsNothing);
      },
    );
  }

  for (final locale in const [Locale('ar'), Locale('en')]) {
    for (final light in [false, true]) {
      testWidgets(
        'Play fits 320 × 640 at 1.3 in ${locale.languageCode}, light=$light',
        (tester) async {
          await _pump(
            tester,
            size: const Size(320, 640),
            textScale: 1.3,
            locale: locale,
            light: light,
            user: guestUser,
          );
          expect(find.byType(GameButton).hitTestable(), findsNWidgets(2));
          final play = _key('home-tab-play');
          final me = _key('home-profile-chip');
          expect(tester.getSize(play).height, greaterThanOrEqualTo(48));
          expect(tester.getSize(play).width, tester.getSize(me).width);
          expect(
            tester.getCenter(play).dx < tester.getCenter(me).dx,
            locale.languageCode == 'en',
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
