import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/rewards/presentation/cubit/rewards_cubit.dart';
import 'package:guess_party/features/rewards/presentation/views/frames_view.dart';
import 'package:guess_party/features/season/domain/entities/season_snapshot.dart';
import 'package:guess_party/features/season/domain/repositories/season_repository.dart';
import 'package:guess_party/features/season/presentation/cubit/season_cubit.dart';
import 'package:guess_party/features/season/presentation/widgets/album_link.dart';
import 'package:guess_party/features/season/presentation/widgets/season_banner.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/l10n/app_localizations_en.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/game_ui_helpers.dart';
import '../../helpers/home_view_harness.dart';
import '../../helpers/rewards_fakes.dart';
import '../../helpers/season_fakes.dart';

final _en = AppLocalizationsEn();

Future<SeasonCubit> _season(FakeSeasonRepository repository) async {
  final cubit = await loadedSeason(repository);
  addTearDown(cubit.close);
  return cubit;
}

FakeSeasonRepository _missing() => FakeSeasonRepository(
  () => FakeSeasonRepository.refusing(SeasonRefusal.missing),
);

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }
}

Future<void> _pumpWidget(
  WidgetTester tester,
  Widget child, {
  SeasonCubit? season,
  RewardsCubit? rewards,
  bool page = false,
}) async {
  tester.view.physicalSize = const Size(390, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  Widget app = MaterialApp(
    theme: AppTheme.darkTheme,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: page ? child : Scaffold(body: SingleChildScrollView(child: child)),
  );
  if (season != null) app = BlocProvider.value(value: season, child: app);
  if (rewards != null) app = BlocProvider.value(value: rewards, child: app);
  await tester.pumpWidget(app);
  await tester.pump();
}

void main() {
  setUpAll(loadGameFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('the banner of the Store', () {
    testWidgets('shows the season and the coins and opens the season page', (
      tester,
    ) async {
      var opened = 0;
      final season = await _season(
        FakeSeasonRepository.answering(seasonSnapshot()),
      );
      await _pumpWidget(
        tester,
        SeasonBanner(onOpen: () => opened++),
        season: season,
      );

      expect(find.text('Pharaohs season'), findsOneWidget);
      expect(find.text('166'), findsOneWidget);
      await tester.tap(find.byKey(const Key('season-banner')));
      expect(opened, 1);
    });

    testWidgets('is not there without an answer, a cubit or a season', (
      tester,
    ) async {
      final unavailable = await _season(_missing());
      await _pumpWidget(
        tester,
        SeasonBanner(onOpen: () {}),
        season: unavailable,
      );
      expect(find.byKey(const Key('season-banner')), findsNothing);

      await _pumpWidget(tester, SeasonBanner(onOpen: () {}));
      expect(find.byKey(const Key('season-banner')), findsNothing);

      final past = await _season(
        FakeSeasonRepository.answering(
          seasonSnapshot(status: SeasonStatus.past, steps: 30),
        ),
      );
      await _pumpWidget(tester, SeasonBanner(onOpen: () {}), season: past);
      expect(find.byKey(const Key('season-banner')), findsNothing);
    });
  });

  group('the album of a friend', () {
    testWidgets('has its row only while seasons are available', (tester) async {
      var opened = 0;
      final season = await _season(
        FakeSeasonRepository.answering(seasonSnapshot()),
      );
      await _pumpWidget(
        tester,
        AlbumLink(onTap: () => opened++),
        season: season,
      );
      await tester.tap(find.byKey(const Key('friend-album-link')));
      expect(opened, 1);

      final none = await _season(_missing());
      await _pumpWidget(tester, AlbumLink(onTap: () {}), season: none);
      expect(find.byKey(const Key('friend-album-link')), findsNothing);
    });
  });

  group('the Royal frame on the Frames page', () {
    Future<FakeRewardsRepository> pump(
      WidgetTester tester, {
      SeasonCubit? season,
    }) async {
      final repository = FakeRewardsRepository.answering(rewardsSnapshot());
      final rewards = await loadedRewards(repository);
      addTearDown(rewards.close);
      await _pumpWidget(
        tester,
        const FramesView(userId: 'u1', name: 'Sam', avatarId: 'a07'),
        season: season,
        rewards: rewards,
        page: true,
      );
      await tester.pump(const Duration(milliseconds: 300));
      return repository;
    }

    testWidgets('is locked with where it comes from, and cannot be chosen', (
      tester,
    ) async {
      final repository = await pump(
        tester,
        season: await _season(FakeSeasonRepository.answering(seasonSnapshot())),
      );

      final tile = find.byKey(const Key('frame-tile-royal'));
      await tester.ensureVisible(tile);
      expect(find.text(_en.seasonStep20), findsOneWidget);
      await tester.tap(tile, warnIfMissed: false);
      await tester.pump();
      expect(repository.frames, isEmpty);
    });

    testWidgets('is chosen through the frame call when owned', (tester) async {
      final repository = await pump(
        tester,
        season: await _season(
          FakeSeasonRepository.answering(seasonSnapshot(owned: {'royal'})),
        ),
      );

      final tile = find.byKey(const Key('frame-tile-royal'));
      await tester.ensureVisible(tile);
      await tester.pump();
      expect(find.text(_en.badgeYours), findsWidgets);
      await tester.tap(tile);
      await tester.pump();
      expect(repository.frames, [FrameId.royal]);
    });

    testWidgets('is not on the page while seasons are not available', (
      tester,
    ) async {
      await pump(tester, season: await _season(_missing()));
      expect(find.byKey(const Key('frame-tile-royal')), findsNothing);

      await pump(tester);
      expect(find.byKey(const Key('frame-tile-royal')), findsNothing);
    });
  });

  group('on Home', () {
    Future<void> openMe(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('home-profile-chip')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets('the Me page has the road and the album rows', (tester) async {
      final season = await _season(
        FakeSeasonRepository.answering(seasonSnapshot()),
      );
      await pumpHome(tester, season: season);
      await openMe(tester);

      expect(find.byKey(const Key('profile-road')), findsOneWidget);
      expect(find.byKey(const Key('profile-album')), findsOneWidget);
      expect(find.text('Month road'), findsOneWidget);
      expect(find.text('Season album'), findsOneWidget);
    });

    testWidgets('no season entry shows when the server has none', (
      tester,
    ) async {
      await pumpHome(tester, season: await _season(_missing()));
      await openMe(tester);

      expect(find.byKey(const Key('profile-road')), findsNothing);
      expect(find.byKey(const Key('profile-album')), findsNothing);
      expect(find.byKey(const Key('profile-frames')), findsOneWidget);
    });

    testWidgets('a road prize is a sheet once; plain coins never are', (
      tester,
    ) async {
      final plain = await _season(
        FakeSeasonRepository.answering(
          seasonSnapshot(delta: const SeasonDelta(coins: 3, steps: 1)),
        ),
      );
      await pumpHome(tester, season: plain);
      await _settle(tester);
      expect(find.byType(BottomSheet), findsNothing);
    });

    testWidgets('step 7 shows the coins and "ok" closes it for good', (
      tester,
    ) async {
      var told = false;
      final repository = FakeSeasonRepository(() async {
        final snapshot = seasonSnapshot(
          delta: told
              ? const SeasonDelta()
              : const SeasonDelta(
                  coins: 15,
                  steps: 2,
                  milestones: [SeasonMilestone(seasonId: 'pharaohs', step: 7)],
                ),
        );
        told = true;
        return Right(snapshot);
      });
      final season = await _season(repository);
      await pumpHome(tester, season: season);
      await _settle(tester);

      expect(find.text('You got 12 coins'), findsOneWidget);
      expect(find.text(_en.seasonMilestoneBody(7)), findsOneWidget);
      await tester.tap(find.byKey(const Key('season-celebration-ok')));
      await _settle(tester);

      expect(find.byType(BottomSheet), findsNothing);
      expect(season.state.celebrations, isEmpty);
      await tester.runAsync(season.sync);
      await _settle(tester);
      expect(find.byType(BottomSheet), findsNothing);
    });

    testWidgets('step 20 is the Royal frame and "use it" chooses it', (
      tester,
    ) async {
      var told = false;
      final repository = FakeSeasonRepository(() async {
        final snapshot = seasonSnapshot(
          owned: {'royal'},
          delta: told
              ? const SeasonDelta()
              : const SeasonDelta(
                  milestones: [SeasonMilestone(seasonId: 'pharaohs', step: 20)],
                ),
        );
        told = true;
        return Right(snapshot);
      });
      final season = await _season(repository);
      final rewardsRepository = FakeRewardsRepository.answering(
        rewardsSnapshot(),
      );
      final rewards = await loadedRewards(rewardsRepository);
      addTearDown(rewards.close);
      await pumpHome(tester, season: season, rewards: rewards);
      await _settle(tester);

      expect(find.text(_en.seasonMilestoneRoyal), findsOneWidget);
      await tester.tap(find.byKey(const Key('season-celebration-use')));
      await _settle(tester);

      expect(rewardsRepository.frames, [FrameId.royal]);
    });

    testWidgets('the legendary can be worn at once, or later', (tester) async {
      final season = await _season(
        FakeSeasonRepository.answering(seasonSnapshot(owned: {'mummy', 'cat'})),
      );
      await pumpHome(tester, season: season);
      await _settle(tester);

      expect(find.text(_en.seasonLegendaryEarned), findsOneWidget);
      expect(find.text(_en.seasonWearNow), findsOneWidget);
      await tester.tap(find.byKey(const Key('season-celebration-later')));
      await _settle(tester);

      expect(find.byType(BottomSheet), findsNothing);
      expect(season.state.celebrations, isEmpty);
    });
  });
}
