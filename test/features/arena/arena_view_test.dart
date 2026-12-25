import '../../helpers/critical_layout.dart';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/game_feedback.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/arena/presentation/views/arena_view.dart';
import 'package:guess_party/features/challenges/domain/entities/weekly_challenges.dart';
import 'package:guess_party/features/challenges/presentation/cubit/challenges_cubit.dart';
import 'package:guess_party/features/cups/domain/entities/cup_summary.dart';
import 'package:guess_party/features/cups/presentation/cubit/cups_cubit.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/features/home/presentation/cubit/home_cubit.dart';
import 'package:guess_party/features/stats/presentation/cubit/badge_summary_cubit.dart';
import 'package:guess_party/shared/design/feature_icon.dart';
import 'package:guess_party/shared/design/tab_title.dart';
import 'package:guess_party/shared/design/game_button.dart';

import '../../helpers/game_ui_helpers.dart';
import '../../helpers/home_shell_harness.dart';
import '../../helpers/stats_fakes.dart';
import '../../helpers/recording_analytics.dart';
import '../challenges/challenges_test_data.dart' hide failed;
import '../cups/cups_test_data.dart';
import '../cups/cups_view_harness.dart' show marker, settle, useSize;

Finder byKey(String value) => find.byKey(Key(value));

Future<GoRouter> _pump(
  WidgetTester tester, {
  required FakeChallengesCubit challenges,
  required FakeCupsRepository repository,
  RecordingAnalytics? analytics,
  bool light = false,
  Locale locale = const Locale('en'),
  double scale = 1,
  Size size = const Size(800, 1500),
}) async {
  useSize(tester, size);
  final cups = CupsCubit(
    repository: repository,
    analytics: analytics ?? RecordingAnalytics(),
  );
  final home = HomeCubit(repository: FakeHomeRepository(fullUser));
  final badges = BadgeSummaryCubit(
    repository: FakeStatsRepository(statsFailure),
    store: FakeBadgeSummaryStore(),
    userId: fullUser.id,
  );
  addTearDown(home.close);
  addTearDown(badges.close);
  final router = testHomeShell(
    initialLocation: AppRoutes.arena,
    challenges: challenges,
    cups: cups,
    home: home,
    badges: badges,
    tabs: {AppRoutes.arena: const ArenaView()},
    pages: [
      GoRoute(
        path: AppRoutes.cupTemplate,
        builder: (_, state) => marker('cup:${state.pathParameters['cupId']}'),
      ),
    ],
  );
  addTearDown(challenges.close);
  addTearDown(cups.close);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    RepositoryProvider<GameFeedback>.value(
      value: SilentGameFeedback(),
      child: MaterialApp.router(
        routerConfig: router,
        theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
      ),
    ),
  );
  await settle(tester);
  return router;
}

FakeChallengesCubit _weekly() =>
    FakeChallengesCubit(initial: ChallengesState(data: sampleChallenges()));
FakeCupsRepository _cups([MyCups? data]) =>
    FakeCupsRepository()..myCups.answer = Right(data ?? sampleMyCups());

MyCups _mixed() => sampleMyCups(
  running: [
    cupSummaryJson(),
    cupSummaryJson(overrides: {'id': 'unranked', 'place': null}),
  ],
  finished: [
    cupSummaryJson(
      overrides: {
        'id': 'winner',
        'name': 'Old cup',
        'ends_in_seconds': 0,
        'champion': true,
      },
    ),
  ],
);

void main() {
  for (final (:size, :scale, :locale) in criticalLayouts) {
    testWidgets('critical layout $size at $scale in ${locale.languageCode}', (
      tester,
    ) async {
      await _pump(
        tester,
        challenges: _weekly(),
        repository: _cups(_mixed()),
        locale: locale,
        scale: scale,
        size: size,
      );
      await expectReachableAction(tester, byKey('cups-create'), size);
      await expectReachableAction(tester, byKey('cups-join'), size);
    });
  }

  setUpAll(loadGameFonts);

  testWidgets('each half shows its own loading state', (tester) async {
    await _pump(
      tester,
      challenges: FakeChallengesCubit(
        initial: const ChallengesState(isLoading: true),
      ),
      repository: FakeCupsRepository(),
    );
    expect(byKey('challenges-loading'), findsOneWidget);
    expect(byKey('cups-loading'), findsOneWidget);
    expect(byKey('cups-create'), findsOneWidget);
  });

  for (final cupsFail in [false, true]) {
    testWidgets(
      '${cupsFail ? 'cups' : 'challenges'} fails and retries independently',
      (tester) async {
        final challenges = cupsFail
            ? _weekly()
            : FakeChallengesCubit(
                initial: const ChallengesState(loadError: AppErrorCode.network),
              );
        final repository = _cups();
        if (cupsFail) repository.myCups.answer = failed(AppErrorCode.network);
        await _pump(tester, challenges: challenges, repository: repository);

        final error = byKey(cupsFail ? 'cups-error' : 'challenges-error');
        expect(error, findsOneWidget);
        expect(
          byKey(cupsFail ? 'challenge-card-play_rounds' : 'cup-card-cup-1'),
          findsOneWidget,
        );
        repository.myCups.answer = Right(sampleMyCups());
        challenges.stateOnLoad = ChallengesState(data: sampleChallenges());
        await tester.tap(
          find.descendant(of: error, matching: find.text('Retry')),
        );
        await settle(tester);
        expect(error, findsNothing);
        expect(challenges.loads, cupsFail ? 1 : 2);
        expect(repository.myCups.calls, cupsFail ? 2 : 1);
      },
    );
  }

  testWidgets('empty cup card has the hook and both actions', (tester) async {
    await _pump(
      tester,
      challenges: _weekly(),
      repository: _cups(sampleMyCups(running: [])),
    );
    final card = byKey('cups-empty');
    for (final child in [
      find.text('Who will grab the cup?'),
      find.text('Play for two weeks. Your best 5 games count.'),
      byKey('cups-create'),
      byKey('cups-join'),
    ]) {
      expect(find.descendant(of: card, matching: child), findsOneWidget);
    }
    expect(
      tester.getTopLeft(byKey('cups-create')).dy,
      tester.getTopLeft(byKey('cups-join')).dy,
    );
  });

  testWidgets(
    'running and finished cards show rank or champion and reload on return',
    (tester) async {
      final repository = _cups(_mixed());
      final router = await _pump(
        tester,
        challenges: _weekly(),
        repository: repository,
      );
      final running = byKey('cup-card-cup-1');
      final finished = byKey('cup-card-winner');
      expect(find.textContaining('6 members, '), findsNWidgets(3));
      expect(find.textContaining('1 day left'), findsNWidgets(2));
      expect(tester.widget<Text>(byKey('cup-card-place-cup-1')).data, '2');
      expect(find.text('Your place'), findsOneWidget);
      expect(byKey('cup-card-place-unranked'), findsNothing);
      expect(find.text('Finished cups'), findsOneWidget);
      expect(
        tester.widget<Text>(byKey('cup-card-champion-winner')).data,
        'Champion',
      );
      expect(
        tester.getTopLeft(running).dy,
        lessThan(tester.getTopLeft(byKey('cups-create')).dy),
      );
      expect(
        tester.getTopLeft(byKey('cups-join')).dy,
        lessThan(tester.getTopLeft(finished).dy),
      );
      await tester.tap(running);
      await settle(tester);
      expect(find.text('cup:cup-1'), findsOneWidget);
      router.pop();
      await settle(tester);
      expect(repository.myCups.calls, 2);
    },
  );

  for (final create in [true, false]) {
    testWidgets(
      '${create ? 'create' : 'join'} opens the cup and reloads on return',
      (tester) async {
        final repository = _cups();
        final analytics = RecordingAnalytics();
        final mode = create ? 'create' : 'join';
        (create ? repository.create : repository.join).answer = const Right(
          'entered',
        );
        final router = await _pump(
          tester,
          challenges: _weekly(),
          repository: repository,
          analytics: analytics,
        );
        await tester.tap(byKey('cups-$mode'));
        await settle(tester);
        final field = byKey('cup-$mode-field');
        final submit = byKey('cup-$mode-submit');
        await tester.enterText(field, create ? ' a ' : '   ');
        await tester.pump();
        expect(tester.widget<GameButton>(submit).onPressed, isNull);
        await tester.enterText(field, create ? '  Friday  ' : ' abcd-2345 ');
        await tester.pump();
        await tester.tap(submit);
        await settle(tester);
        expect(find.text('cup:entered'), findsOneWidget);
        expect(
          repository.log,
          contains(create ? 'create:Friday' : 'join:abcd-2345'),
        );
        expect(analytics.names, [create ? 'cup_created' : 'cup_joined']);
        final beforeReturn = repository.myCups.calls;
        router.pop();
        await settle(tester);
        expect(repository.myCups.calls, beforeReturn + 1);
      },
    );
  }

  testWidgets('shows progress and announces a newly perfect week once', (
    tester,
  ) async {
    final challenges = _weekly();
    await _pump(tester, challenges: challenges, repository: _cups());
    final row = byKey('challenge-card-play_rounds');
    expect(
      find.descendant(of: row, matching: find.text('4 of 5')),
      findsOneWidget,
    );
    final bar = find.descendant(
      of: row,
      matching: find.byType(LinearProgressIndicator),
    );
    expect(tester.widget<LinearProgressIndicator>(bar).value, 0.8);
    expect(byKey('challenge-done-spot_impostor'), findsOneWidget);
    expect(find.text('2 weeks in a row'), findsOneWidget);
    expect(byKey('challenges-perfect-week'), findsNothing);
    expect(find.byType(SnackBar), findsNothing);

    const announcement = ChallengeAnnouncement(
      id: 1,
      keys: [ChallengeKey.playRounds],
    );
    final data = sampleChallenges(overrides: perfectJson());
    challenges.setState(
      ChallengesState(data: data, announcement: announcement),
    );
    await settle(tester);
    expect(find.text('Challenge complete!'), findsOneWidget);
    expect(find.text('Perfect week! You finished all 3'), findsOneWidget);
    expect(find.text('New challenges on Saturday'), findsOneWidget);
    expect(find.text('Your streak is safe this week'), findsOneWidget);
    expect(find.text('Done'), findsNWidgets(3));

    // The long rule is behind the info button, not on the card.
    expect(byKey('challenges-rule'), findsNothing);
    await tester.ensureVisible(byKey('challenges-rule-info'));
    await tester.tap(byKey('challenges-rule-info'));
    await settle(tester);
    expect(
      tester.widget<Text>(byKey('challenges-rule')).data,
      'Online rounds you vote in count. A game counts after 3 of them.',
    );
    await tester.tap(find.text('Got it!'));
    await settle(tester);
    expect(byKey('challenges-rule'), findsNothing);

    challenges.setState(
      ChallengesState(data: data, announcement: announcement, isLoading: true),
    );
    await tester.pump();
    ScaffoldMessenger.of(
      tester.element(find.byType(ArenaView)),
    ).hideCurrentSnackBar();
    await settle(tester);
    expect(find.byType(SnackBar), findsNothing);
  });

  for (final locale in const [Locale('ar'), Locale('en')]) {
    for (final light in [true, false]) {
      testWidgets('320 × 640 at 1.3 in ${locale.languageCode}, light=$light', (
        tester,
      ) async {
        await _pump(
          tester,
          challenges: _weekly(),
          repository: _cups(_mixed()),
          locale: locale,
          light: light,
          size: const Size(320, 640),
          scale: 1.3,
        );
        final arabic = locale.languageCode == 'ar';
        expect(
          find.descendant(
            of: find.byType(TabTitle),
            matching: find.text(arabic ? 'الساحة' : 'Arena'),
          ),
          findsOneWidget,
        );
        expect(find.text(arabic ? '4 من 5' : '4 of 5'), findsOneWidget);
        expect(
          tester
              .widget<FeatureIcon>(
                find.descendant(
                  of: byKey('challenge-card-spot_impostor'),
                  matching: find.byType(FeatureIcon),
                ),
              )
              .feature,
          GameFeature.shield,
        );
        await tester.ensureVisible(byKey('cup-card-winner'));
        await settle(tester);
        final create = tester.getRect(byKey('cups-create'));
        final join = tester.getRect(byKey('cups-join'));
        if (arabic) {
          expect(create.top, join.top);
          expect(create.left, greaterThan(join.right));
        } else {
          expect(create.bottom, lessThan(join.top));
        }
        for (final button in [create, join]) {
          expect(button.height, greaterThanOrEqualTo(44));
          expect(button.left, greaterThanOrEqualTo(0));
          expect(button.right, lessThanOrEqualTo(320));
        }
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('Arena has no back button in the shell', (tester) async {
    await _pump(tester, challenges: _weekly(), repository: _cups());
    expect(find.byType(BackButton), findsNothing);
  });

  testWidgets(
    'pull to refresh preserves both sections and reports two failures once',
    (tester) async {
      final challenges = _weekly()
        ..stateOnLoad = ChallengesState(
          data: sampleChallenges(),
          loadError: AppErrorCode.network,
        );
      final repository = _cups();
      await _pump(tester, challenges: challenges, repository: repository);
      repository.myCups.answer = failed(AppErrorCode.network);

      await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(challenges.loads, 2);
      expect(repository.myCups.calls, 2);
      expect(byKey('challenge-card-play_rounds'), findsOneWidget);
      expect(byKey('cup-card-cup-1'), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await settle(tester);
      expect(find.byType(SnackBar), findsNothing);
    },
  );
}
