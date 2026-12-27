import 'dart:async';
import 'dart:ui' show Tristate;

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/services/game_feedback.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/rewards/domain/entities/rewards_snapshot.dart';
import 'package:guess_party/features/rewards/domain/repositories/rewards_repository.dart';
import 'package:guess_party/features/rewards/presentation/cubit/rewards_cubit.dart';
import 'package:guess_party/features/rewards/presentation/views/frames_view.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/l10n/app_localizations_ar.dart';
import 'package:guess_party/l10n/app_localizations_en.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/game_ui_helpers.dart';
import '../../helpers/rewards_fakes.dart';

final _en = AppLocalizationsEn();
final _ar = AppLocalizationsAr();

class _Page {
  _Page(this.repo, this.cubit);

  final FakeRewardsRepository repo;
  final RewardsCubit cubit;

  FrameId get headerFrame => _headerAvatar.frameId;

  PlayerAvatar get _headerAvatar =>
      _tester.widget(find.byKey(const Key('frames-header-avatar')));

  late WidgetTester _tester;
}

Future<_Page> _pump(
  WidgetTester tester,
  FakeRewardsRepository repo, {
  Locale locale = const Locale('en'),
  bool dark = true,
  Size size = const Size(390, 844),
  double scale = 1,
}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = await loadedRewards(repo);
  await tester.pumpWidget(
    RepositoryProvider<GameFeedback>.value(
      value: SilentGameFeedback(),
      child: BlocProvider.value(
        value: cubit,
        child: MaterialApp(
          theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: const FramesView(userId: 'u1', name: 'Sam', avatarId: 'a07'),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return _Page(repo, cubit).._tester = tester;
}

Future<void> _close(WidgetTester tester, _Page page) async {
  await tester.pumpWidget(const SizedBox());
  await tester.runAsync(page.cubit.close);
}

Finder _tile(String frame) => find.byKey(Key('frame-tile-$frame'));

Future<void> _tapTile(WidgetTester tester, String frame) async {
  await tester.ensureVisible(_tile(frame));
  await tester.pump();
  await tester.tap(_tile(frame), warnIfMissed: false);
  await tester.pump();
}

final _flameExpires = rewardsNow.add(const Duration(days: 12));

void main() {
  setUpAll(loadGameFonts);

  group('states', () {
    testWidgets('before earning: plain in use, the rest locked with progress', (
      tester,
    ) async {
      final page = await _pump(
        tester,
        FakeRewardsRepository.answering(rewardsSnapshot()),
      );

      expect(page.headerFrame, FrameId.plain);
      expect(find.text(_en.framesTitle), findsOneWidget);
      expect(find.text(_en.framesEarnSection), findsOneWidget);
      expect(find.text(_en.framesPackSection), findsOneWidget);
      expect(find.text(_en.framesFlameSection), findsOneWidget);
      expect(find.text(_en.framesInUse), findsOneWidget);
      expect(find.text('18 of 30 games'), findsOneWidget);
      expect(find.text('2 of 4 weeks'), findsOneWidget);
      // The pack header and its three cards.
      expect(find.text(_en.framesSoon), findsNWidgets(4));
      expect(find.text(_en.framesOnlineOnly), findsOneWidget);
      expect(find.text(_en.framesFlameLockedTitle), findsOneWidget);
      expect(
        find.text('Two challenges each week unlock it for 15 days'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('frames-unavailable')), findsNothing);

      // Nothing locked can be chosen, and nothing is saved by trying.
      for (final frame in ['laurel', 'moon', 'crown', 'ice', 'flowers']) {
        await _tapTile(tester, frame);
      }
      expect(page.repo.frames, isEmpty);
      await _close(tester, page);
    });

    testWidgets('partly done and owned: the owned frame can be chosen', (
      tester,
    ) async {
      final page = await _pump(
        tester,
        FakeRewardsRepository.answering(rewardsSnapshot(laurel: true)),
      );

      expect(find.text(_en.badgeYours), findsOneWidget); // laurel
      expect(find.text(_en.framesInUse), findsOneWidget);
      expect(find.text('2 of 4 weeks'), findsOneWidget);
      expect(find.text('18 of 30 games'), findsNothing);
      await _close(tester, page);
    });

    testWidgets('in use: the owned frame is marked and the header wears it', (
      tester,
    ) async {
      final page = await _pump(
        tester,
        FakeRewardsRepository.answering(
          rewardsSnapshot(frame: FrameId.laurel, laurel: true),
        ),
      );

      expect(page.headerFrame, FrameId.laurel);
      expect(find.text(_en.framesInUse), findsOneWidget);
      final semantics = tester.ensureSemantics();
      // Already in use: selected, and nothing more to tap.
      final node = tester.getSemantics(_tile('laurel')).getSemanticsData();
      expect(node.label, 'Golden laurel, In use');
      expect(node.flagsCollection.isSelected, Tristate.isTrue);
      expect(node.hasAction(SemanticsAction.tap), isFalse);
      semantics.dispose();
      await _close(tester, page);
    });

    testWidgets('the server missing: locked frames, a calm retry, no crash', (
      tester,
    ) async {
      final repo = FakeRewardsRepository(FakeRewardsRepository.missing);
      final page = await _pump(tester, repo);

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('frames-unavailable')), findsOneWidget);
      expect(find.text(_en.framesUnavailable), findsOneWidget);
      expect(page.headerFrame, FrameId.plain);
      expect(find.text(_en.framesInUse), findsOneWidget);
      for (final frame in ['laurel', 'moon']) {
        await _tapTile(tester, frame);
      }
      expect(repo.frames, isEmpty);
      // No error bar, no scary words.
      expect(find.byType(SnackBar), findsNothing);

      // It opens again when the server is there.
      final reads = repo.reads;
      repo.read = () async => Right(rewardsSnapshot(laurel: true));
      await tester.tap(find.text(_en.retry));
      await tester.pumpAndSettle();
      expect(repo.reads, reads + 1);
      expect(find.byKey(const Key('frames-unavailable')), findsNothing);
      expect(find.text(_en.badgeYours), findsOneWidget);
      await _close(tester, page);
    });

    testWidgets('a network error is as calm as a missing server', (
      tester,
    ) async {
      final repo = FakeRewardsRepository(
        () async => const Left(RewardsFailure('REWARDS_UNAVAILABLE')),
      );
      final page = await _pump(tester, repo);

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('frames-unavailable')), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      await _close(tester, page);
    });

    testWidgets('it asks the server when the page opens, without polling', (
      tester,
    ) async {
      final repo = FakeRewardsRepository.answering(rewardsSnapshot());
      final page = await _pump(tester, repo);
      // Two reads while the Cubit was made, one when the page opened.
      expect(repo.reads, 3);
      await tester.pump(const Duration(minutes: 10));
      expect(repo.reads, 3);
      await _close(tester, page);
    });
  });

  group('choosing', () {
    testWidgets('the header follows the answer of the server, not the tap', (
      tester,
    ) async {
      final repo = FakeRewardsRepository.answering(
        rewardsSnapshot(laurel: true),
      );
      final page = await _pump(tester, repo);
      final answer = Completer<RewardsSnapshot>();
      repo.save = () async => Right(await answer.future);

      await _tapTile(tester, 'laurel');
      expect(repo.frames, [FrameId.laurel]);
      expect(page.headerFrame, FrameId.plain);

      answer.complete(rewardsSnapshot(frame: FrameId.laurel, laurel: true));
      await tester.pumpAndSettle();
      expect(page.headerFrame, FrameId.laurel);
      expect(find.text(_en.framesInUse), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      await _close(tester, page);
    });

    testWidgets('a failed save keeps the old choice and says so shortly', (
      tester,
    ) async {
      final repo = FakeRewardsRepository.answering(
        rewardsSnapshot(laurel: true),
      );
      final page = await _pump(tester, repo);
      repo.save = () async => const Left(RewardsFailure('FRAME_LOCKED'));

      await _tapTile(tester, 'laurel');
      await tester.pumpAndSettle();

      expect(page.headerFrame, FrameId.plain);
      expect(find.text(_en.framesSaveFailed), findsOneWidget);
      // The plain card is still the one in use, and it can be tried again.
      expect(find.text(_en.framesInUse), findsOneWidget);
      repo.save = null;
      await tester.pump(const Duration(seconds: 10));
      await _tapTile(tester, 'laurel');
      await tester.pumpAndSettle();
      expect(repo.frames, [FrameId.laurel, FrameId.laurel]);
      await _close(tester, page);
    });

    testWidgets('while saving, a second tap saves nothing more', (
      tester,
    ) async {
      final repo = FakeRewardsRepository.answering(
        rewardsSnapshot(laurel: true, moon: true),
      );
      final page = await _pump(tester, repo);
      final answer = Completer<RewardsSnapshot>();
      repo.save = () async => Right(await answer.future);

      // Two taps with no frame in between.
      await tester.ensureVisible(_tile('laurel'));
      await tester.pump();
      final laurel = tester.getCenter(_tile('laurel'));
      final moon = tester.getCenter(_tile('moon'));
      await tester.tapAt(laurel);
      await tester.tapAt(laurel);
      await tester.tapAt(moon);
      await tester.pump();
      expect(repo.frames, [FrameId.laurel]);

      answer.complete(rewardsSnapshot(frame: FrameId.laurel, laurel: true));
      await tester.pumpAndSettle();
      expect(repo.frames, [FrameId.laurel]);
      await _close(tester, page);
    });

    testWidgets('the plain frame can be chosen again', (tester) async {
      final repo = FakeRewardsRepository.answering(
        rewardsSnapshot(frame: FrameId.moon, moon: true),
      );
      final page = await _pump(tester, repo);
      expect(page.headerFrame, FrameId.moon);
      repo.save = () async => Right(rewardsSnapshot(moon: true));

      await _tapTile(tester, 'plain');
      await tester.pumpAndSettle();
      expect(repo.frames, [FrameId.plain]);
      expect(page.headerFrame, FrameId.plain);
      await _close(tester, page);
    });
  });

  group('flame picture', () {
    testWidgets('owned: shows the days left, uses it and stops using it', (
      tester,
    ) async {
      final repo = FakeRewardsRepository.answering(
        rewardsSnapshot(flameExpires: _flameExpires),
      );
      final page = await _pump(tester, repo);

      expect(find.text(_en.badgeYours), findsOneWidget); // the flame
      expect(find.text('12 days left'), findsOneWidget);
      repo.save = () async => Right(
        rewardsSnapshot(flameExpires: _flameExpires, flameEquipped: true),
      );
      await tester.tap(find.text(_en.framesFlameUse));
      await tester.pumpAndSettle();
      expect(repo.flames, [true]);
      expect(
        find.descendant(
          of: find.byKey(const Key('flame-card')),
          matching: find.text(_en.framesFlameInUse),
        ),
        findsOneWidget,
      );
      expect(find.text(_en.framesFlameStop), findsOneWidget);

      repo.save = () async =>
          Right(rewardsSnapshot(flameExpires: _flameExpires));
      await tester.tap(find.text(_en.framesFlameStop));
      await tester.pumpAndSettle();
      expect(repo.flames, [true, false]);
      expect(find.text(_en.framesFlameUse), findsOneWidget);
      await _close(tester, page);
    });

    testWidgets('a failed switch keeps the flame as it was', (tester) async {
      final repo = FakeRewardsRepository.answering(
        rewardsSnapshot(flameExpires: _flameExpires),
      );
      final page = await _pump(tester, repo);
      repo.save = () async => const Left(RewardsFailure('FLAME_LOCKED'));

      await tester.tap(find.text(_en.framesFlameUse));
      await tester.pumpAndSettle();
      expect(find.text(_en.framesSaveFailed), findsOneWidget);
      expect(find.text(_en.framesFlameUse), findsOneWidget);
      await _close(tester, page);
    });

    testWidgets('an ended flame is locked again', (tester) async {
      final page = await _pump(
        tester,
        FakeRewardsRepository.answering(
          rewardsSnapshot(
            flameExpires: rewardsNow.subtract(const Duration(days: 1)),
          ),
        ),
      );
      expect(find.text(_en.framesFlameLockedTitle), findsOneWidget);
      expect(find.text(_en.framesFlameUse), findsNothing);
      await _close(tester, page);
    });
  });

  group('words', () {
    testWidgets('the Arabic page says what the drawing says', (tester) async {
      final page = await _pump(
        tester,
        FakeRewardsRepository.answering(rewardsSnapshot()),
        locale: const Locale('ar'),
      );
      for (final text in [
        'إطار صورتك',
        'اكسبه باللعب',
        'عادي',
        'مستخدم',
        'الغار الدهبي',
        '18 من 30 جيم',
        'قمر الليل',
        '2 من 4 أسابيع',
        'باقة التيجان',
        'قريب',
        'تاج الملك',
        'تاج التلج',
        'تاج الورد',
        'صورة الشعلة',
        'العب أسبوعين ورا بعض',
        'تحديين كل أسبوع، وتفتح 15 يوم',
      ]) {
        expect(find.text(text), findsWidgets, reason: text);
      }
      await _close(tester, page);
    });

    test('Arabic day counts are grammatical', () {
      expect(
        [
          for (final n in [1, 2, 3, 10, 11, 12, 15, 99, 100]) _ar.framesDays(n),
        ],
        [
          'يوم',
          'يومين',
          '3 أيام',
          '10 أيام',
          '11 يوم',
          '12 يوم',
          '15 يوم',
          '99 يوم',
          '100 يوم',
        ],
      );
      expect(
        [
          for (final n in [1, 2, 3, 12]) _ar.framesDaysLeft(n),
        ],
        ['فاضل يوم', 'فاضل يومين', 'فاضل 3 أيام', 'فاضل 12 يوم'],
      );
      expect(_ar.framesGamesProgress(18, 30), '18 من 30 جيم');
      expect(_ar.framesWeeksProgress(2, 4), '2 من 4 أسابيع');
      expect(_ar.framesWeeksProgress(1, 3), '1 من 3 أسابيع');
    });

    test('English day counts', () {
      expect(_en.framesDays(1), '1 day');
      expect(_en.framesDays(15), '15 days');
      expect(_en.framesDaysLeft(1), '1 day left');
      expect(_en.framesDaysLeft(12), '12 days left');
    });
  });

  group('layout', () {
    final sizes = const [Size(320, 568), Size(390, 844), Size(430, 932)];
    final states = <String, RewardsSnapshot?>{
      'locked': rewardsSnapshot(),
      'owned': rewardsSnapshot(
        frame: FrameId.laurel,
        laurel: true,
        moon: true,
        flameExpires: _flameExpires,
        flameEquipped: true,
      ),
      'missing': null,
    };
    for (final locale in const [Locale('ar'), Locale('en')]) {
      for (final dark in [true, false]) {
        for (final size in sizes) {
          for (final scale in [1.3, 2.0]) {
            for (final MapEntry(key: name, value: snapshot) in states.entries) {
              testWidgets('${locale.languageCode} ${dark ? 'dark' : 'light'} '
                  '${size.width.toInt()}x${size.height.toInt()} '
                  'x$scale $name: scrolls, no overflow', (tester) async {
                final repo = snapshot == null
                    ? FakeRewardsRepository(FakeRewardsRepository.missing)
                    : FakeRewardsRepository.answering(snapshot);
                final page = await _pump(
                  tester,
                  repo,
                  locale: locale,
                  dark: dark,
                  size: size,
                  scale: scale,
                );
                expect(tester.takeException(), isNull);
                // The whole page can be reached, down to the flame card.
                await tester.drag(
                  find.byType(SingleChildScrollView).first,
                  const Offset(0, -3000),
                );
                await tester.pump();
                expect(tester.takeException(), isNull);
                final flame = find.byKey(const Key('flame-card'));
                expect(flame, findsOneWidget);
                final box = tester.getRect(flame);
                expect(box.left, greaterThanOrEqualTo(0));
                expect(box.right, lessThanOrEqualTo(size.width));
                expect(box.bottom, lessThanOrEqualTo(size.height));
                await _close(tester, page);
              });
            }
          }
        }
      }
    }
  });

  group('semantics', () {
    testWidgets('locked cards say so with their progress', (tester) async {
      final page = await _pump(
        tester,
        FakeRewardsRepository.answering(rewardsSnapshot()),
      );
      final handle = tester.ensureSemantics();
      expect(
        tester.getSemantics(_tile('laurel')).label,
        'Golden laurel, Locked, 18 of 30 games',
      );
      expect(
        tester.getSemantics(_tile('moon')).label,
        'Night moon, Locked, 2 of 4 weeks',
      );
      expect(
        tester.getSemantics(_tile('crown')).label,
        "King's crown, Locked, Soon",
      );
      expect(tester.getSemantics(_tile('plain')).label, 'Plain, In use');
      expect(
        tester
            .getSemantics(_tile('laurel'))
            .getSemanticsData()
            .flagsCollection
            .isEnabled,
        Tristate.isFalse,
      );
      handle.dispose();
      await _close(tester, page);
    });

    testWidgets('the locked flame card speaks its progress', (tester) async {
      final page = await _pump(
        tester,
        FakeRewardsRepository.answering(rewardsSnapshot(flameStreak: 1)),
      );
      final handle = tester.ensureSemantics();
      expect(
        find.bySemanticsLabel(
          'Play two weeks in a row, Two challenges each week unlock it for '
          '15 days, Locked, 1 of 2 weeks',
        ),
        findsOneWidget,
      );
      handle.dispose();
      await _close(tester, page);
    });

    testWidgets('the owned flame card says how long it stays', (tester) async {
      final page = await _pump(
        tester,
        FakeRewardsRepository.answering(
          rewardsSnapshot(flameExpires: _flameExpires),
        ),
      );
      final handle = tester.ensureSemantics();
      expect(find.bySemanticsLabel('Yours, 12 days left'), findsOneWidget);
      expect(find.bySemanticsLabel(_en.framesFlameUse), findsOneWidget);
      handle.dispose();
      await _close(tester, page);
    });

    testWidgets('an owned card is a button you can tap to use', (tester) async {
      final page = await _pump(
        tester,
        FakeRewardsRepository.answering(rewardsSnapshot(moon: true)),
      );
      final handle = tester.ensureSemantics();
      final node = tester.getSemantics(_tile('moon')).getSemanticsData();
      expect(node.label, 'Night moon, Yours');
      expect(node.flagsCollection.isButton, isTrue);
      expect(node.flagsCollection.isEnabled, Tristate.isTrue);
      expect(node.hasAction(SemanticsAction.tap), isTrue);
      handle.dispose();
      await _close(tester, page);
    });
  });
}
