import 'dart:ui' show Tristate;

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/season/data/models/season_snapshot_model.dart';
import 'package:guess_party/features/season/domain/entities/season_album.dart';
import 'package:guess_party/features/season/domain/entities/season_snapshot.dart';
import 'package:guess_party/features/season/domain/repositories/season_repository.dart';
import 'package:guess_party/features/season/presentation/cubit/season_cubit.dart';
import 'package:guess_party/features/season/presentation/views/album_view.dart';
import 'package:guess_party/features/season/presentation/views/road_view.dart';
import 'package:guess_party/features/season/presentation/views/season_view.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/l10n/app_localizations_en.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/game_ui_helpers.dart';
import '../../helpers/season_fakes.dart';

final _en = AppLocalizationsEn();

Future<SeasonCubit> _cubit(
  WidgetTester tester,
  FakeSeasonRepository repository,
) async {
  SharedPreferences.setMockInitialValues({});
  final cubit = SeasonCubit(repository: repository, users: SwitchableUser());
  addTearDown(cubit.close);
  await cubit.sync();
  return cubit;
}

Future<void> _show(
  WidgetTester tester,
  SeasonCubit cubit,
  Widget page, {
  Size size = const Size(390, 1100),
  double textScale = 1,
  Locale locale = const Locale('en'),
  bool light = false,
  bool still = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 24, bottom: 16);
  tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 16);
  addTearDown(tester.view.reset);
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: still);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await tester.pumpWidget(
    BlocProvider.value(
      value: cubit,
      child: MaterialApp(
        theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: page,
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

RoadView _road({VoidCallback? onOpen}) => RoadView(
  userId: 'u1',
  name: 'Sam',
  avatarId: 'a07',
  onOpenSeason: onOpen ?? () {},
);

SeasonView _shop({WearAvatar? wear}) =>
    SeasonView(userId: 'u1', name: 'Sam', avatarId: 'a07', onWear: wear);

/// A server that tells what a day earned once, like the real one.
FakeSeasonRepository _earningOnce(SeasonDelta delta, {int steps = 13}) {
  var told = false;
  return FakeSeasonRepository(() async {
    final snapshot = seasonSnapshot(
      steps: steps,
      delta: told ? const SeasonDelta() : delta,
    );
    told = true;
    return Right(snapshot);
  });
}

void main() {
  testWidgets('the server answer from before the launch opens every page', (
    tester,
  ) async {
    final cubit = await _cubit(
      tester,
      FakeSeasonRepository.answering(
        SeasonSnapshotModel.fromJson(prelaunchJson),
      ),
    );

    await _show(tester, cubit, _road());
    expect(find.byKey(const Key('road-not-started')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await _show(tester, cubit, _shop());
    expect(find.byKey(const Key('season-not-started')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await _show(tester, cubit, const AlbumView(userId: 'u1', name: 'Sam'));
    expect(find.byKey(const Key('album-upcoming-pharaohs')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  setUpAll(loadGameFonts);

  group('road page', () {
    testWidgets('the current step: face, prizes and one summary', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final cubit = await _cubit(
        tester,
        FakeSeasonRepository.answering(seasonSnapshot()),
      );
      await _show(tester, cubit, _road());

      expect(find.text('Month road'), findsOneWidget);
      expect(find.text('Pharaohs season'), findsOneWidget);
      expect(find.text(_en.seasonStepsLeft(17)), findsOneWidget);
      expect(find.text('166'), findsOneWidget);
      expect(find.byKey(const Key('road-face')), findsOneWidget);
      expect(find.text('+12'), findsNWidgets(3));
      expect(find.text('+150'), findsOneWidget);
      expect(find.text('20'), findsOneWidget);
      // The number of every step that is still to come, none of those done.
      expect(find.text('15'), findsOneWidget);
      expect(find.text('26'), findsOneWidget);
      expect(find.text('3'), findsNothing);
      // One spoken summary, not thirty nodes.
      expect(find.bySemanticsLabel(_en.seasonRoadSummary(13)), findsOneWidget);
      expect(tester.takeException(), isNull);
      handle.dispose();
    });

    testWidgets('the same page in Arabic and in the light theme', (
      tester,
    ) async {
      final cubit = await _cubit(
        tester,
        FakeSeasonRepository.answering(seasonSnapshot()),
      );
      await _show(
        tester,
        cubit,
        _road(),
        locale: const Locale('ar'),
        light: true,
      );

      expect(find.text('طريق الشهر'), findsOneWidget);
      expect(find.text('فاضلك 17 خطوة على شنطة الكوينز'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a small phone at large text scrolls and shows the rules', (
      tester,
    ) async {
      final cubit = await _cubit(
        tester,
        FakeSeasonRepository.answering(seasonSnapshot()),
      );
      await _show(
        tester,
        cubit,
        _road(),
        size: const Size(320, 640),
        textScale: 1.6,
      );

      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.byKey(const Key('road-rules')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const Key('road-rules')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the gains of the rules end at the edge of the card', (
      tester,
    ) async {
      final cubit = await _cubit(
        tester,
        FakeSeasonRepository.answering(seasonSnapshot()),
      );
      await _show(tester, cubit, _road());
      final card = find.byKey(const Key('road-rules'));
      final l10n = AppLocalizations.of(tester.element(card));
      final rtl = Directionality.of(tester.element(card)) == TextDirection.rtl;
      // The margin and the padding of the card, 16 each.
      final edge = tester.getRect(card).deflate(32);
      for (final gain in [
        l10n.seasonRuleDailyGain,
        l10n.seasonRuleWeekendGain,
      ]) {
        final text = tester.getRect(find.text(gain));
        expect(
          rtl ? text.left : text.right,
          moreOrLessEquals(rtl ? edge.left : edge.right, epsilon: 0.5),
        );
      }
    });

    testWidgets('the moving cat is only used when motion is allowed', (
      tester,
    ) async {
      final cubit = await _cubit(
        tester,
        FakeSeasonRepository.answering(seasonSnapshot()),
      );
      await _show(tester, cubit, _road(), still: false);
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('road-hero')), findsOneWidget);
    });

    testWidgets('the hero opens the season page', (tester) async {
      var opened = 0;
      final cubit = await _cubit(
        tester,
        FakeSeasonRepository.answering(seasonSnapshot()),
      );
      await _show(tester, cubit, _road(onOpen: () => opened++));

      await tester.tap(find.byKey(const Key('road-hero')));
      expect(opened, 1);
    });

    testWidgets('a finished road has all ticks and says so', (tester) async {
      final cubit = await _cubit(
        tester,
        FakeSeasonRepository.answering(seasonSnapshot(steps: 30)),
      );
      await _show(tester, cubit, _road());

      expect(find.text(_en.seasonRoadDone), findsWidgets);
      expect(find.byKey(const Key('road-face')), findsNothing);
      expect(find.text('29'), findsNothing);
    });

    testWidgets('an upcoming season shows its start day and no road', (
      tester,
    ) async {
      final cubit = await _cubit(
        tester,
        FakeSeasonRepository.answering(
          seasonSnapshot(status: SeasonStatus.upcoming, steps: 0),
        ),
      );
      await _show(tester, cubit, _road());

      expect(find.byKey(const Key('road-not-started')), findsOneWidget);
      expect(find.text('Starts 1 January'), findsWidgets);
      expect(find.byKey(const Key('road-face')), findsNothing);
    });

    testWidgets('a server without seasons says so, and retry asks again', (
      tester,
    ) async {
      final repository = FakeSeasonRepository(
        () => FakeSeasonRepository.refusing(SeasonRefusal.missing),
      );
      final cubit = await _cubit(tester, repository);
      await _show(tester, cubit, _road());

      expect(find.text(_en.seasonUnavailable), findsOneWidget);
      final before = repository.syncs;
      await tester.tap(find.byKey(const Key('season-notice-action')));
      await tester.pump();
      expect(repository.syncs, greaterThan(before));
    });

    testWidgets('the coins and steps of a plain day are one short line', (
      tester,
    ) async {
      final cubit = await _cubit(
        tester,
        _earningOnce(const SeasonDelta(coins: 3, steps: 1)),
      );
      await _show(tester, cubit, _road());
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('You got 3 coins and 1 step'), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      expect(cubit.state.unseenCoins, 0);
    });

    testWidgets('choosing which road moves', (tester) async {
      String? chosen;
      final roads = [
        Season(
          id: 'old',
          startsAt: DateTime.utc(2026, 11, 30, 22),
          endsAt: DateTime.utc(2026, 12, 31, 22),
          status: SeasonStatus.past,
          steps: 12,
          completedAt: null,
          items: const [],
        ),
        seasonSnapshot().seasons.single,
      ];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: RoadChooser(
              roads: roads,
              chosen: 'pharaohs',
              busy: false,
              onChoose: (id) => chosen = id,
            ),
          ),
        ),
      );

      await tester.tap(find.text('old'));
      expect(chosen, 'old');
      chosen = null;
      await tester.tap(find.text('Pharaohs season'));
      expect(chosen, isNull, reason: 'the road that moves is not a button');
      for (final id in ['old', 'pharaohs']) {
        final size = tester.getSize(find.byKey(Key('road-choice-$id')));
        expect(size.height, greaterThanOrEqualTo(48));
      }
    });
  });

  group('season page', () {
    testWidgets('what is for sale, what is owned and what is coming', (
      tester,
    ) async {
      final cubit = await _cubit(
        tester,
        FakeSeasonRepository.answering(seasonSnapshot()),
      );
      await _show(tester, cubit, _shop());

      expect(find.text('Pharaohs season'), findsOneWidget);
      expect(find.text('12 days left'), findsOneWidget);
      expect(find.text('Pharaoh Cat'), findsOneWidget);
      expect(find.text(_en.seasonLegendaryHint), findsOneWidget);
      expect(find.text('Cheeky Mummy'), findsOneWidget);
      expect(find.text(_en.seasonOwned), findsOneWidget);
      for (final price in [90, 105, 170]) {
        expect(find.byKey(Key('season-price-$price')), findsOneWidget);
      }
      expect(find.byKey(const Key('season-price-75')), findsNothing);
      expect(find.text('Royal frame'), findsOneWidget);
      expect(find.text(_en.seasonRoyalNote), findsOneWidget);
      expect(find.text(_en.seasonLegendaryNote), findsOneWidget);
    });

    testWidgets('the whole set says "soon" and cannot be pressed', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final repository = FakeSeasonRepository.answering(seasonSnapshot());
      final cubit = await _cubit(tester, repository);
      await _show(tester, cubit, _shop());

      expect(find.text('Soon'), findsOneWidget);
      expect(find.textContaining('EGP'), findsNothing);
      await tester.tap(find.byKey(const Key('season-buy-all')));
      await tester.pump();
      expect(find.byType(AlertDialog), findsNothing);
      expect(repository.bought, isEmpty);
      final node = tester.getSemantics(find.byKey(const Key('season-buy-all')));
      expect(node.flagsCollection.isEnabled, Tristate.isFalse);
      handle.dispose();
    });

    testWidgets(
      'a price the player cannot pay says how many coins are missing',
      (tester) async {
        final repository = FakeSeasonRepository.answering(
          seasonSnapshot(coins: 50),
        );
        final cubit = await _cubit(tester, repository);
        await _show(tester, cubit, _shop());

        await tester.tap(find.byKey(const Key('season-item-hippo')));
        await tester.pump();

        expect(find.text('You need 40 more coins'), findsOneWidget);
        expect(find.byType(AlertDialog), findsNothing);
        expect(repository.bought, isEmpty);
      },
    );

    testWidgets('buying asks once, then buys and offers to wear it', (
      tester,
    ) async {
      final worn = <String>[];
      final repository = FakeSeasonRepository.answering(seasonSnapshot())
        ..save = (() async =>
            Right(seasonSnapshot(coins: 76, owned: {'mummy', 'hippo'})));
      final cubit = await _cubit(tester, repository);
      await _show(
        tester,
        cubit,
        _shop(
          wear: (id) async {
            worn.add(id);
            return true;
          },
        ),
      );

      await tester.tap(find.byKey(const Key('season-item-hippo')));
      await tester.pumpAndSettle();
      expect(find.text('Buy Blue Hippo?'), findsOneWidget);
      expect(find.text(_en.seasonBuyPays), findsOneWidget);
      expect(find.text(_en.seasonBuyKeep), findsOneWidget);
      expect(find.text('90'), findsWidgets);
      expect(find.text('76'), findsWidgets);
      expect(repository.bought, isEmpty, reason: 'nothing before the answer');

      await tester.tap(find.byKey(const Key('season-buy-confirm')));
      await tester.pumpAndSettle();

      expect(repository.bought, [('hippo', 90)]);
      expect(find.text('Blue Hippo is yours now'), findsOneWidget);
      expect(worn, isEmpty, reason: 'buying wears nothing by itself');

      await tester.tap(find.text(_en.seasonWearNow));
      await tester.pumpAndSettle();
      expect(worn, ['a51']);
    });

    testWidgets('two quick taps open one dialog and buy once', (tester) async {
      final repository = FakeSeasonRepository.answering(seasonSnapshot());
      final cubit = await _cubit(tester, repository);
      await _show(tester, cubit, _shop());

      final tile = find.byKey(const Key('season-item-hippo'));
      await tester.tap(tile);
      await tester.tap(tile, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);

      await tester.tap(find.byKey(const Key('season-buy-confirm')));
      await tester.pumpAndSettle();
      expect(repository.bought, hasLength(1));
    });

    testWidgets('cancelling buys nothing', (tester) async {
      final repository = FakeSeasonRepository.answering(seasonSnapshot());
      final cubit = await _cubit(tester, repository);
      await _show(tester, cubit, _shop());

      await tester.tap(find.byKey(const Key('season-item-croc')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('season-buy-cancel')));
      await tester.pumpAndSettle();

      expect(repository.bought, isEmpty);
    });

    testWidgets('the victory move is bought like the others, nothing to wear', (
      tester,
    ) async {
      final repository =
          FakeSeasonRepository.answering(seasonSnapshot(coins: 300))
            ..save = (() async =>
                Right(seasonSnapshot(coins: 130, owned: {'mummy', 'pyramid'})));
      final cubit = await _cubit(tester, repository);
      await _show(tester, cubit, _shop(wear: (_) async => true));

      await tester.tap(find.byKey(const Key('season-item-pyramid')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('season-buy-confirm')));
      await tester.pumpAndSettle();

      expect(repository.bought, [('pyramid', 170)]);
      expect(find.text('Pyramid Dance is yours now'), findsOneWidget);
      expect(find.text(_en.seasonWearNow), findsNothing);
    });

    testWidgets('a changed price says so and reloads', (tester) async {
      final repository = FakeSeasonRepository.answering(seasonSnapshot())
        ..save = (() =>
            FakeSeasonRepository.refusing(SeasonRefusal.priceChanged));
      final cubit = await _cubit(tester, repository);
      await _show(tester, cubit, _shop());
      final before = repository.syncs;

      await tester.tap(find.byKey(const Key('season-item-hippo')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('season-buy-confirm')));
      await tester.pumpAndSettle();

      expect(find.text(_en.seasonPriceChanged), findsOneWidget);
      expect(repository.syncs, greaterThan(before));
    });

    testWidgets('an item that is already owned cannot be bought again', (
      tester,
    ) async {
      final repository = FakeSeasonRepository.answering(seasonSnapshot());
      final cubit = await _cubit(tester, repository);
      await _show(tester, cubit, _shop());

      await tester.tap(find.byKey(const Key('season-item-mummy')));
      await tester.pump();

      expect(find.byType(AlertDialog), findsNothing);
      expect(repository.bought, isEmpty);
    });

    testWidgets('an upcoming season shows its start day and no prices', (
      tester,
    ) async {
      final cubit = await _cubit(
        tester,
        FakeSeasonRepository.answering(
          seasonSnapshot(status: SeasonStatus.upcoming, steps: 0),
        ),
      );
      await _show(tester, cubit, _shop());

      expect(find.text('Starts 1 January'), findsOneWidget);
      expect(find.byKey(const Key('season-not-started')), findsOneWidget);
      expect(find.byKey(const Key('season-buy-all')), findsNothing);
      expect(find.textContaining('Buy'), findsNothing);
    });

    testWidgets('a finished season shows no days left', (tester) async {
      final cubit = await _cubit(
        tester,
        FakeSeasonRepository.answering(
          seasonSnapshot(status: SeasonStatus.past, steps: 30),
        ),
      );
      await _show(tester, cubit, _shop());

      expect(find.textContaining('days left'), findsNothing);
    });

    testWidgets('a server without seasons: message and retry', (tester) async {
      final cubit = await _cubit(
        tester,
        FakeSeasonRepository(
          () => FakeSeasonRepository.refusing(SeasonRefusal.missing),
        ),
      );
      await _show(tester, cubit, _shop());

      expect(find.text(_en.seasonUnavailable), findsOneWidget);
      expect(find.byKey(const Key('season-notice-action')), findsOneWidget);
    });

    for (final (name, size, scale) in [
      ('320 px wide', const Size(320, 700), 1.0),
      ('text scale 1.6', const Size(390, 844), 1.6),
      ('both', const Size(320, 640), 1.6),
    ]) {
      for (final light in [false, true]) {
        testWidgets('$name, ${light ? 'light' : 'dark'}: no overflow', (
          tester,
        ) async {
          final cubit = await _cubit(
            tester,
            FakeSeasonRepository.answering(seasonSnapshot()),
          );
          await _show(
            tester,
            cubit,
            _shop(),
            size: size,
            textScale: scale,
            light: light,
            locale: const Locale('ar'),
          );
          await tester.scrollUntilVisible(
            find.byKey(const Key('season-buy-all')),
            300,
            scrollable: find.byType(Scrollable).first,
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('album', () {
    testWidgets('the Pharaohs complete, as in the drawing', (tester) async {
      final cubit = await _cubit(
        tester,
        FakeSeasonRepository.answering(
          seasonSnapshot(
            owned: {'mummy', 'hippo', 'croc', 'pyramid', 'cat', 'royal'},
            steps: 30,
            completedAt: DateTime.utc(2027, 1, 25),
          ),
        ),
      );
      await _show(
        tester,
        cubit,
        const AlbumView(userId: 'u1', name: 'Sam', avatarId: 'a07'),
        size: const Size(390, 700),
      );

      expect(find.text('Season album'), findsOneWidget);
      expect(find.text('Sam'), findsOneWidget);
      expect(find.text(_en.seasonAlbumTagline), findsOneWidget);
      expect(find.text('Pharaohs'), findsOneWidget);
      expect(find.text(_en.seasonComplete), findsOneWidget);
      expect(find.text('؟'), findsNothing);
    });

    testWidgets('the ring around the face is only for who owns or wears one', (
      tester,
    ) async {
      FrameId ring() => tester
          .widget<PlayerAvatar>(
            find.descendant(
              of: find.byKey(const Key('album-summary')),
              matching: find.byType(PlayerAvatar),
            ),
          )
          .frameId;
      const album = AlbumView(userId: 'u1', name: 'Sam', avatarId: 'a07');

      final without = await _cubit(
        tester,
        FakeSeasonRepository.answering(seasonSnapshot()),
      );
      await _show(tester, without, album, size: const Size(390, 700));
      expect(ring(), FrameId.plain);

      // A fresh tree for each cubit: the page keeps the one it started with.
      await tester.pumpWidget(const SizedBox());
      final owning = await _cubit(
        tester,
        FakeSeasonRepository.answering(seasonSnapshot(owned: {'royal'})),
      );
      await _show(tester, owning, album, size: const Size(390, 700));
      expect(ring(), FrameId.royal);

      await tester.pumpWidget(const SizedBox());
      // A friend shows what the friend wears, whatever this player owns.
      final friends = FakeSeasonRepository.answering(
        seasonSnapshot(owned: {'royal'}),
      )..album = ((_) async => const Right(SeasonAlbum([])));
      await _show(
        tester,
        await _cubit(tester, friends),
        const AlbumView(
          userId: 'f1',
          friendId: 'f1',
          name: 'Dee',
          frame: FrameId.laurel,
        ),
        size: const Size(390, 700),
      );
      await tester.pump();
      expect(ring(), FrameId.laurel);
    });

    testWidgets('what is missing is a "?" and the count is shown', (
      tester,
    ) async {
      final cubit = await _cubit(
        tester,
        FakeSeasonRepository.answering(seasonSnapshot()),
      );
      await _show(
        tester,
        cubit,
        const AlbumView(userId: 'u1', name: 'Sam', avatarId: 'a07'),
        size: const Size(390, 700),
      );

      expect(find.text('1 of 4'), findsOneWidget);
      expect(find.text('؟'), findsNWidgets(3));
      expect(find.text(_en.seasonComplete), findsNothing);
    });

    testWidgets('a season that has not started is a line with its day', (
      tester,
    ) async {
      final cubit = await _cubit(
        tester,
        FakeSeasonRepository.answering(
          seasonSnapshot(status: SeasonStatus.upcoming, steps: 0),
        ),
      );
      await _show(
        tester,
        cubit,
        const AlbumView(userId: 'u1', name: 'Sam'),
        size: const Size(390, 700),
      );

      expect(find.byKey(const Key('album-upcoming-pharaohs')), findsOneWidget);
      expect(find.text('Starts 1 January'), findsOneWidget);
      expect(find.byKey(const Key('album-pharaohs')), findsNothing);
    });

    testWidgets('a friend\'s album comes from the server', (tester) async {
      final repository = FakeSeasonRepository.answering(seasonSnapshot())
        ..album = ((id) async => Right(
          SeasonAlbum([
            AlbumSeason(
              id: 'pharaohs',
              completedAt: DateTime.utc(2027, 1, 25),
              items: [
                for (final item in seasonSnapshot(
                  owned: {'mummy', 'hippo', 'croc', 'pyramid', 'cat'},
                ).seasons.single.items)
                  item,
              ],
            ),
          ]),
        ));
      final cubit = await _cubit(tester, repository);
      await _show(
        tester,
        cubit,
        const AlbumView(
          userId: 'f1',
          friendId: 'f1',
          name: 'Dee',
          avatarId: 'a10',
        ),
        size: const Size(390, 700),
      );
      await tester.pump();

      expect(find.text('Dee'), findsOneWidget);
      expect(find.byKey(const Key('album-pharaohs')), findsOneWidget);
      expect(find.text(_en.seasonComplete), findsOneWidget);
    });

    testWidgets('an album the server refuses looks the same for every reason', (
      tester,
    ) async {
      final cubit = await _cubit(
        tester,
        FakeSeasonRepository.answering(seasonSnapshot()),
      );
      await _show(
        tester,
        cubit,
        const AlbumView(
          userId: 'f1',
          friendId: 'f1',
          name: 'Dee',
          avatarId: 'a10',
        ),
        size: const Size(390, 700),
      );
      await tester.pump();

      expect(find.text(_en.seasonAlbumUnavailable), findsOneWidget);
      expect(find.byKey(const Key('album-pharaohs')), findsNothing);
    });

    testWidgets('320 px wide at text scale 1.6 in Arabic: no overflow', (
      tester,
    ) async {
      final cubit = await _cubit(
        tester,
        FakeSeasonRepository.answering(
          seasonSnapshot(
            owned: {'mummy', 'hippo', 'croc', 'pyramid', 'cat'},
            completedAt: DateTime.utc(2027, 1, 25),
          ),
        ),
      );
      await _show(
        tester,
        cubit,
        const AlbumView(userId: 'u1', name: 'شوقي', avatarId: 'a07'),
        size: const Size(320, 640),
        textScale: 1.6,
        locale: const Locale('ar'),
        light: true,
      );

      expect(tester.takeException(), isNull);
    });
  });
}
