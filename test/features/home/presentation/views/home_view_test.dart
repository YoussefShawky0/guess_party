import 'dart:async';
import 'dart:ui' as ui;

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/config/app_config.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/home/domain/entities/user_info.dart';
import 'package:guess_party/features/home/presentation/cubit/home_cubit.dart';
import 'package:guess_party/features/home/presentation/cubit/home_state.dart';
import 'package:guess_party/features/home/presentation/views/home_view.dart';
import 'package:guess_party/features/home/presentation/views/profile_view.dart';
import 'package:guess_party/features/home/presentation/views/widgets/home_action_buttons.dart';
import 'package:guess_party/features/home/presentation/views/widgets/home_now/home_now_card.dart';
import 'package:guess_party/features/stats/domain/badge_summary.dart';
import 'package:guess_party/features/stats/domain/entities/player_stats.dart';
import 'package:guess_party/features/stats/domain/repositories/stats_repository.dart';
import 'package:guess_party/features/stats/presentation/cubit/badge_summary_cubit.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/crew_scene.dart';
import 'package:guess_party/shared/design/crew_scene_art.dart';
import 'package:guess_party/shared/design/crew_scene_lamp.dart';
import 'package:guess_party/shared/design/crew_scene_lamp_painters.dart';
import 'package:guess_party/shared/design/crew_scene_title.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/widgets/game_dialog.dart';
import 'package:in_app_update/in_app_update.dart';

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
  FakeHomeRepository? repository,
  String initialLocation = AppRoutes.home,
  StatsRepository? stats,
  FakeBadgeSummaryStore? store,
  Locale locale = const Locale('en'),
  bool light = false,
  double textScale = 1,
  Size size = const Size(360, 640),
  HomeView? view,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 24, bottom: 16);
  tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 16);
  addTearDown(tester.view.reset);

  final home = HomeCubit(repository: repository ?? FakeHomeRepository(user));
  final badges = BadgeSummaryCubit(
    repository: stats ?? FakeStatsRepository(statsFailure),
    store: store ?? FakeBadgeSummaryStore(),
    userId: user.id,
  );
  final router = testHomeShell(
    initialLocation: initialLocation,
    home: home,
    badges: badges,
    ownsCubits: true,
    tabs: {
      AppRoutes.home: view ?? const HomeView(config: _config),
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
    RepaintBoundary(
      key: const Key('capture-home'),
      child: routerApp(
        router,
        locale: locale,
        textScale: textScale,
        theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
      ),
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

class _LoadingHomeRepository extends FakeHomeRepository {
  _LoadingHomeRepository() : super(fullUser);

  var load = Completer<Either<Failure, UserInfo>>();

  @override
  Future<Either<Failure, UserInfo>> getCurrentUser() => load.future;
}

CrewLampPainter _lampPainter(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((paint) => paint.painter)
    .whereType<CrewLampPainter>()
    .single;

double _tabBarLight(WidgetTester tester) => tester
    .widget<Opacity>(
      find.ancestor(of: _key('home-tab-bar'), matching: find.byType(Opacity)),
    )
    .opacity;

void main() {
  setUpAll(loadGameFonts);

  testWidgets('390×844 loading render masks the artwork and tab bar', (
    tester,
  ) async {
    await _pump(
      tester,
      repository: _LoadingHomeRepository(),
      size: const Size(390, 844),
      locale: const Locale('ar'),
    );
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      _key('capture-home'),
    );
    final image = boundary.toImageSync();
    addTearDown(image.dispose);
    final bytes = (await tester.runAsync(
      () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
    ))!;
    int pixel(int x, int y) => bytes.getUint32((image.width * y + x) * 4);

    final frame = _lampPainter(tester).frame;
    final cardRow = (frame.top + 287 * frame.scale).round();
    final barRow = tester.getCenter(_key('home-tab-bar')).dy.round();
    final dark = (CrewSceneColors.nightSky.toARGB32() << 8) | 0xff;
    for (final row in [cardRow, barRow]) {
      expect([
        for (var x = 0; x < image.width; x++) pixel(x, row),
      ], everyElement(dark & 0xffffffff));
    }
    final tableLineRow = (frame.top + 252 * frame.scale).round();
    expect(pixel(image.width ~/ 2, tableLineRow), dark & 0xffffffff);
  });

  for (final locale in [const Locale('en'), const Locale('ar')]) {
    testWidgets('Home lights in place once after loading ($locale)', (
      tester,
    ) async {
      final repository = _LoadingHomeRepository();
      final router = await _pump(
        tester,
        repository: repository,
        locale: locale,
        size: const Size(320, 568),
        textScale: 2,
      );

      final home = find.byType(HomeView);
      final context = tester.element(home);
      final l10n = context.l10n;
      final cubit = context.read<HomeCubit>();
      final controls = [
        (find.text(l10n.homeOpenRoom), l10n.homeOpenRoom),
        (find.text(l10n.homeEnterCode), l10n.homeEnterCode),
        (_key('home-settings-button'), l10n.settings),
      ];
      final title = find.byType(CrewSceneTitle);
      final titleRect = tester.getRect(title);
      final painter = _lampPainter(tester);
      final lamp = painter.lamp;
      final bar = _key('home-tab-bar');
      final tab = _key('home-tab-arena');
      final tabLabel = RegExp('^${RegExp.escape(l10n.arenaTitle)},');
      final barRect = tester.getRect(bar);
      expect(lamp.isOn, isFalse);
      expect(lamp.light, 0);
      expect(lamp.night, 1);
      expect(lamp.shade, 1);
      expect(_tabBarLight(tester), 0);
      expect(tab.hitTestable(), findsNothing);
      expect(find.bySemanticsLabel(tabLabel), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      for (final (control, label) in controls) {
        expect(control, findsOneWidget);
        expect(control.hitTestable(), findsNothing);
        expect(find.bySemanticsLabel(label), findsNothing);
      }
      final controlRects = controls
          .map((entry) => tester.getRect(entry.$1))
          .toList();

      final frame = painter.frame;
      await tester.tapAt(
        Offset(frame.lampX, frame.lampTop + 16 * frame.lampScale),
      );
      await tester.tapAt(tester.getCenter(tab));
      await _settle(tester);
      expect(router.routeInformationProvider.value.uri.path, AppRoutes.home);
      expect(lamp.isOn, isFalse);
      expect(lamp.light, 0);

      repository.load.complete(const Right(fullUser));
      await tester.pump();
      await tester.pump();
      expect(lamp.isOn, isTrue);
      expect(lamp.light, 0);
      expect(lamp.shade, 1);
      await tester.pump(const Duration(milliseconds: 72));
      final firstFlash = lamp.light;
      expect(firstFlash, greaterThan(0));
      expect(lamp.shade, closeTo(1 - 72 / 600, 1e-6));
      expect(_tabBarLight(tester), closeTo(1 - lamp.shade, 1e-6));
      await tester.pump(const Duration(milliseconds: 60));
      expect(lamp.light, lessThan(firstFlash));
      expect(lamp.shade, closeTo(1 - 132 / 600, 1e-6));
      expect(_tabBarLight(tester), closeTo(1 - lamp.shade, 1e-6));
      await tester.pump(const Duration(milliseconds: 468));
      expect(lamp.light, 1);
      expect(lamp.night, 0);
      expect(lamp.shade, 0);
      expect(_tabBarLight(tester), 1);
      expect(tester.getRect(bar), barRect);
      expect(tab.hitTestable(), findsOneWidget);
      expect(find.bySemanticsLabel(tabLabel), findsOneWidget);
      expect(tester.getRect(title), titleRect);
      expect(controls.map((entry) => tester.getRect(entry.$1)), controlRects);
      for (final (control, label) in controls) {
        expect(control.hitTestable(), findsOneWidget);
        expect(find.bySemanticsLabel(label), findsOneWidget);
      }
      expect(tester.takeException(), isNull);

      await cubit.changeAvatar('test-avatar');
      await tester.pump();
      router.go(AppRoutes.arena);
      await tester.pump();
      router.go(AppRoutes.home);
      await tester.pump();
      expect(_lampPainter(tester).lamp, same(lamp));
      expect(lamp.light, 1);

      await tester.tap(_key('crew-lamp'));
      await tester.pump();
      await tester.pump(lampOffLength);
      expect(lamp.shade, lampNightOpacity);
      expect(_tabBarLight(tester), 1);
    });
  }

  testWidgets('reduced motion keeps loading dark and lights Home immediately', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final repository = _LoadingHomeRepository();
    await _pump(tester, repository: repository);
    final lamp = _lampPainter(tester).lamp;
    expect(lamp.light, 0);
    expect(_tabBarLight(tester), 0);

    repository.load.complete(const Right(fullUser));
    await tester.pump();
    await tester.pump();
    expect(lamp.light, 1);
    expect(lamp.night, 0);
    expect(_tabBarLight(tester), 1);
    expect(_key('home-settings-button').hitTestable(), findsOneWidget);
  });

  testWidgets('an initial Home error shows the localized error', (
    tester,
  ) async {
    final repository = _LoadingHomeRepository();
    await _pump(tester, repository: repository);
    final l10n = tester.element(find.byType(HomeView)).l10n;
    const failure = ServerFailure('load failed');
    repository.load.complete(const Left(failure));
    await tester.pump();
    await tester.pump();
    expect(
      find.text(
        l10n.errorWithMessage(localizedErrorMessage(l10n, failure.code)),
      ),
      findsOneWidget,
    );
    expect(_key('home-settings-button').hitTestable(), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(_tabBarLight(tester), 1);
    await tester.tap(_key('home-tab-arena'));
    await _settle(tester);
    expect(find.text('tab:${AppRoutes.arena}'), findsOneWidget);
  });

  testWidgets('another tab breaks the first-load wait', (tester) async {
    final repository = _LoadingHomeRepository();
    final router = await _pump(tester, repository: repository);
    expect(_tabBarLight(tester), 0);
    router.go(AppRoutes.arena);
    await _settle(tester);
    expect(_tabBarLight(tester), 1);
    await tester.tap(_key('home-tab-play'));
    await _settle(tester);
    expect(_tabBarLight(tester), 1);
  });

  testWidgets('a deep link to another tab starts with a usable bar', (
    tester,
  ) async {
    await _pump(
      tester,
      repository: _LoadingHomeRepository(),
      initialLocation: AppRoutes.arena,
    );
    expect(_tabBarLight(tester), 1);
    expect(_key('home-tab-play').hitTestable(), findsOneWidget);
  });

  testWidgets('later loading and sign-out keep the bar available', (
    tester,
  ) async {
    final repository = _LoadingHomeRepository();
    await _pump(tester, repository: repository);
    final cubit = tester.element(find.byType(HomeView)).read<HomeCubit>();
    repository.load.complete(const Right(fullUser));
    await tester.pump();
    await tester.pump();
    await tester.pump(lampOnLength);

    repository.load = Completer();
    final reload = cubit.loadUserInfo();
    await tester.pump();
    expect(cubit.state, isA<HomeLoading>());
    expect(_tabBarLight(tester), 1);
    expect(_key('home-tab-arena').hitTestable(), findsOneWidget);
    repository.load.complete(const Right(fullUser));
    await reload;
    await tester.pump();
    expect(_tabBarLight(tester), 1);

    await cubit.signOutUser();
    await tester.pump();
    expect(cubit.state, isA<HomeSignedOut>());
    expect(_tabBarLight(tester), 1);
  });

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

  group('the update offer', () {
    final available = AppUpdateInfo(
      updateAvailability: UpdateAvailability.updateAvailable,
      immediateUpdateAllowed: false,
      immediateAllowedPreconditions: null,
      flexibleUpdateAllowed: true,
      flexibleAllowedPreconditions: null,
      availableVersionCode: 2,
      installStatus: InstallStatus.unknown,
      packageName: 'test',
      clientVersionStalenessDays: null,
      updatePriority: 0,
    );

    testWidgets('opens when Home is the page in front', (tester) async {
      final check = Completer<AppUpdateInfo?>();
      await _pump(
        tester,
        view: HomeView(config: _config, checkForUpdate: (_) => check.future),
      );

      check.complete(available);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(GameDialog), findsOneWidget);
    });

    testWidgets('waits while a room page covers Home', (tester) async {
      final check = Completer<AppUpdateInfo?>();
      final router = await _pump(
        tester,
        view: HomeView(config: _config, checkForUpdate: (_) => check.future),
      );
      unawaited(router.push(AppRoutes.joinRoom));
      await tester.pump(const Duration(milliseconds: 500));

      check.complete(available);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(GameDialog), findsNothing);

      router.pop();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(GameDialog), findsOneWidget);
    });
  });
}
