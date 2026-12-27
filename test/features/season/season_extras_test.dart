import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/services/game_feedback.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/rewards/presentation/cubit/rewards_cubit.dart';
import 'package:guess_party/features/rewards/presentation/views/frames_view.dart';
import 'package:guess_party/features/season/domain/entities/season_snapshot.dart';
import 'package:guess_party/features/season/domain/repositories/season_repository.dart';
import 'package:guess_party/features/season/presentation/cubit/season_cubit.dart';
import 'package:guess_party/features/season/presentation/views/season_view.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/l10n/app_localizations_ar.dart';
import 'package:guess_party/l10n/app_localizations_en.dart';
import 'package:guess_party/shared/design/name_color.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/game_ui_helpers.dart';
import '../../helpers/rewards_fakes.dart';
import '../../helpers/season_fakes.dart';

final _en = AppLocalizationsEn();
final _ar = AppLocalizationsAr();

Future<void> _show(
  WidgetTester tester,
  Widget page, {
  SeasonCubit? season,
  RewardsCubit? rewards,
  Locale locale = const Locale('en'),
  bool light = false,
  Size size = const Size(390, 1400),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  Widget app = RepositoryProvider<GameFeedback>.value(
    value: SilentGameFeedback(),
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
  );
  if (season != null) app = BlocProvider.value(value: season, child: app);
  if (rewards != null) app = BlocProvider.value(value: rewards, child: app);
  await tester.pumpWidget(app);
  for (var i = 0; i < 3; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

Future<SeasonCubit> _season(FakeSeasonRepository repository) async {
  final cubit = await loadedSeason(repository);
  addTearDown(cubit.close);
  return cubit;
}

void main() {
  setUpAll(loadGameFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('the switch of an owned victory dance', () {
    final pyramidSwitch = find.byKey(const Key('season-switch-pyramid'));

    testWidgets('is only on an item the player owns', (tester) async {
      final season = await _season(
        FakeSeasonRepository.answering(seasonSnapshot()),
      );
      await _show(
        tester,
        const SeasonView(userId: 'u1', name: 'Sam'),
        season: season,
      );
      expect(find.byKey(const Key('season-item-pyramid')), findsOneWidget);
      expect(pyramidSwitch, findsNothing);
      expect(find.byType(Switch), findsNothing);
    });

    testWidgets('a screen reader reaches the switch', (tester) async {
      final handle = tester.ensureSemantics();
      final season = await _season(
        FakeSeasonRepository.answering(seasonSnapshot(owned: {'pyramid'})),
      );
      await _show(
        tester,
        const SeasonView(userId: 'u1', name: 'Sam'),
        season: season,
      );
      final owner = tester.binding.renderViews.first.owner!.semanticsOwner!;
      final switches = <SemanticsData>[];
      void visit(SemanticsNode node) {
        final data = node.getSemanticsData();
        if (data.value == 'Off') switches.add(data);
        node.visitChildren((child) {
          visit(child);
          return true;
        });
      }

      visit(owner.rootSemanticsNode!);
      expect(switches, hasLength(1));
      expect(switches.single.hasAction(SemanticsAction.tap), isTrue);
      handle.dispose();
    });

    for (final (locale, on, off) in [
      (const Locale('en'), 'On', 'Off'),
      (const Locale('ar'), 'شغّالة', 'مقفولة'),
    ]) {
      testWidgets('turns the dance on and off (${locale.languageCode})', (
        tester,
      ) async {
        final repository = FakeSeasonRepository.answering(
          seasonSnapshot(owned: {'pyramid'}),
        );
        final season = await _season(repository);
        await _show(
          tester,
          const SeasonView(userId: 'u1', name: 'Sam'),
          season: season,
          locale: locale,
        );
        expect(find.text(off), findsOneWidget);
        expect(find.text(on), findsNothing);
        expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);

        // The server answers with the dance on.
        repository.save = () async =>
            Right(seasonSnapshot(owned: {'pyramid'}, victoryId: 'pyramid'));
        await tester.tap(find.byType(Switch));
        await _show(
          tester,
          const SeasonView(userId: 'u1', name: 'Sam'),
          season: season,
          locale: locale,
        );
        expect(repository.extras, [(nameColor: null, victoryId: 'pyramid')]);
        expect(find.text(on), findsOneWidget);
        expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);

        repository.save = () async => Right(seasonSnapshot(owned: {'pyramid'}));
        await tester.tap(find.byType(Switch));
        await tester.pump();
        expect(repository.extras.last, (nameColor: null, victoryId: 'none'));
      });
    }

    testWidgets('a refusal says so and keeps the switch', (tester) async {
      final repository = FakeSeasonRepository.answering(
        seasonSnapshot(owned: {'pyramid'}),
      );
      final season = await _season(repository);
      await _show(
        tester,
        const SeasonView(userId: 'u1', name: 'Sam'),
        season: season,
      );
      repository.save = () =>
          FakeSeasonRepository.refusing(SeasonRefusal.itemLocked);
      await tester.tap(find.byType(Switch));
      await tester.pump();
      await tester.pump();
      expect(find.text(_en.seasonActionFailed), findsOneWidget);
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    });

    testWidgets('fits two tiles at 320 wide and text scale 1.6', (
      tester,
    ) async {
      final season = await _season(
        FakeSeasonRepository.answering(
          seasonSnapshot(owned: {'pyramid', 'mummy'}),
        ),
      );
      await _show(
        tester,
        const SeasonView(userId: 'u1', name: 'Sam'),
        season: season,
        locale: const Locale('ar'),
        size: const Size(320, 1800),
        textScale: 1.6,
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(Switch), findsOneWidget);
    });
  });

  group('the name colour on the Frames page', () {
    Future<(FakeSeasonRepository, SeasonCubit)> page(
      WidgetTester tester,
      SeasonSnapshot snapshot, {
      Locale locale = const Locale('en'),
      bool light = false,
      Size size = const Size(390, 1800),
      double textScale = 1,
    }) async {
      final repository = FakeSeasonRepository.answering(snapshot);
      final season = await _season(repository);
      final rewards = await loadedRewards(
        FakeRewardsRepository.answering(rewardsSnapshot()),
      );
      addTearDown(rewards.close);
      await _show(
        tester,
        const FramesView(userId: 'u1', name: 'Sam', avatarId: 'a07'),
        season: season,
        rewards: rewards,
        locale: locale,
        light: light,
        size: size,
        textScale: textScale,
      );
      await tester.ensureVisible(find.byKey(const Key('name-color-gold')));
      await tester.pump();
      return (repository, season);
    }

    testWidgets('gold is locked until step 10', (tester) async {
      final (repository, _) = await page(tester, seasonSnapshot());
      expect(find.text(_en.seasonNameColorTitle), findsOneWidget);
      expect(find.text(_en.seasonStep10), findsOneWidget);
      await tester.tap(
        find.byKey(const Key('name-color-gold')),
        warnIfMissed: false,
      );
      await tester.pump();
      expect(repository.extras, isEmpty);
    });

    testWidgets('an owned gold is chosen and put back', (tester) async {
      final owned = seasonSnapshot(extras: const ['gold']);
      final (repository, _) = await page(tester, owned);
      expect(find.text(_en.seasonStep10), findsNothing);
      repository.save = () async =>
          Right(seasonSnapshot(extras: const ['gold'], nameColor: 'gold'));
      await tester.tap(find.byKey(const Key('name-color-gold')));
      await tester.pump();
      await tester.pump();
      expect(repository.extras, [(nameColor: 'gold', victoryId: null)]);

      await tester.ensureVisible(find.byKey(const Key('name-color-none')));
      repository.save = () async => Right(owned);
      await tester.tap(find.byKey(const Key('name-color-none')));
      await tester.pump();
      await tester.pump();
      expect(repository.extras.last, (nameColor: 'none', victoryId: null));
    });

    for (final (locale, title, step) in [
      (const Locale('ar'), 'لون اسمك', 'الخطوة 10 في طريق الشهر'),
      (const Locale('en'), 'Your name colour', 'Step 10 of the month road'),
    ]) {
      for (final light in [true, false]) {
        testWidgets(
          'fits 320 wide at 1.6 (${locale.languageCode}, light=$light)',
          (tester) async {
            await page(
              tester,
              seasonSnapshot(),
              locale: locale,
              light: light,
              size: const Size(320, 2400),
              textScale: 1.6,
            );
            expect(find.text(title), findsOneWidget);
            expect(find.text(step), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }

    testWidgets('is hidden when the season is unavailable', (tester) async {
      final season = await _season(
        FakeSeasonRepository(
          () => FakeSeasonRepository.refusing(SeasonRefusal.missing),
        ),
      );
      final rewards = await loadedRewards(
        FakeRewardsRepository.answering(rewardsSnapshot()),
      );
      addTearDown(rewards.close);
      await _show(
        tester,
        const FramesView(userId: 'u1', name: 'Sam', avatarId: 'a07'),
        season: season,
        rewards: rewards,
      );
      expect(find.text(_en.seasonNameColorTitle), findsNothing);
      expect(find.byKey(const Key('name-color-gold')), findsNothing);
    });

    test('the words are in both languages', () {
      expect(_ar.seasonNameColorTitle, 'لون اسمك');
      expect(_ar.seasonSwitchOn, 'شغّالة');
      expect(_ar.seasonSwitchOff, 'مقفولة');
      expect(NameColor.gold.name, 'gold');
    });
  });
}
