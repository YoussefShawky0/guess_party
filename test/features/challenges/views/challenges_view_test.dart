import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/features/challenges/domain/entities/weekly_challenges.dart';
import 'package:guess_party/features/challenges/presentation/cubit/challenges_cubit.dart';
import 'package:guess_party/features/challenges/presentation/views/challenges_view.dart';

import '../../../helpers/game_ui_helpers.dart';
import '../../friends/views/friends_view_fakes.dart';
import '../challenges_test_data.dart';

ChallengesState _data({Map<String, Object?> overrides = const {}}) =>
    ChallengesState(data: sampleChallenges(overrides: overrides));

Future<FakeChallengesCubit> _pump(
  WidgetTester tester,
  ChallengesState state, {
  Locale locale = const Locale('en'),
  double textScale = 1,
  Size size = const Size(800, 3000),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = FakeChallengesCubit(initial: state);
  addTearDown(cubit.close);

  final router = testRouter(
    home: BlocProvider<ChallengesCubit>.value(
      value: cubit,
      child: const ChallengesView(),
    ),
    pages: [AppRoutes.createRoom],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    routerApp(router, locale: locale, textScale: textScale),
  );
  // The background animates forever: never pumpAndSettle.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  return cubit;
}

Finder _card(String key) => find.byKey(Key('challenge-card-$key'));

Finder _in(String key, Finder matching) =>
    find.descendant(of: _card(key), matching: matching);

void main() {
  setUpAll(loadGameFonts);

  testWidgets('shows progress next to its own challenge', (tester) async {
    await _pump(tester, _data());

    // Three cards, in the server's order.
    final cards = find.byWidgetPredicate(
      (w) => w.key.toString().contains('challenge-card-'),
    );
    expect(cards, findsNWidgets(3));
    expect(
      tester.getTopLeft(_card('play_rounds')).dy,
      lessThan(tester.getTopLeft(_card('spot_impostor')).dy),
    );
    expect(
      tester.getTopLeft(_card('spot_impostor')).dy,
      lessThan(tester.getTopLeft(_card('different_players')).dy),
    );

    // Each title and its numbers sit in the same card, and only there.
    expect(_in('play_rounds', find.text('Play 5 rounds')), findsOneWidget);
    expect(_in('play_rounds', find.text('4 of 5')), findsOneWidget);
    expect(
      _in('different_players', find.text('Play with 3 different players')),
      findsOneWidget,
    );
    expect(_in('different_players', find.text('0 of 3')), findsOneWidget);
    expect(find.text('4 of 5'), findsOneWidget);
    expect(find.text('0 of 3'), findsOneWidget);
    expect(_in('different_players', find.text('4 of 5')), findsNothing);
    expect(_in('play_rounds', find.text('0 of 3')), findsNothing);

    // Bars match the progress.
    double bar(String key) => tester
        .widget<LinearProgressIndicator>(
          _in(key, find.byType(LinearProgressIndicator)),
        )
        .value!;
    expect(bar('play_rounds'), closeTo(0.8, 1e-9));
    expect(bar('different_players'), 0);
  });

  testWidgets('an earned challenge is full and says done', (tester) async {
    await _pump(tester, _data());

    expect(
      _in('spot_impostor', find.text('Spot the impostor 2 times')),
      findsOneWidget,
    );
    expect(_in('spot_impostor', find.text('Done')), findsOneWidget);
    expect(_in('spot_impostor', find.textContaining(' of ')), findsNothing);
    expect(
      tester
          .widget<LinearProgressIndicator>(
            _in('spot_impostor', find.byType(LinearProgressIndicator)),
          )
          .value,
      1,
    );
    // Only the earned one says done.
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('titles state the goal with its target', (tester) async {
    await _pump(
      tester,
      _data(
        overrides: {
          'earned_count': 0,
          'challenges': [
            challengeJson('play_games', target: 2),
            challengeJson('play_categories', target: 2),
            challengeJson('score_points', target: 30),
          ],
        },
      ),
    );

    expect(find.text('Play 2 games'), findsOneWidget);
    expect(find.text('Play 2 different categories'), findsOneWidget);
    expect(find.text('Score 30 points'), findsOneWidget);
  });

  testWidgets('a challenge this app does not know is not drawn', (
    tester,
  ) async {
    await _pump(
      tester,
      _data(
        overrides: {
          'earned_count': 1,
          'challenges': [
            challengeJson('play_rounds', progress: 1),
            challengeJson('future_key', progress: 9, earned: true),
            challengeJson('different_players', target: 3),
          ],
        },
      ),
    );

    expect(
      find.byWidgetPredicate(
        (w) => w.key.toString().contains('challenge-card-'),
      ),
      findsNWidgets(2),
    );
    expect(tester.takeException(), isNull);
  });

  group('streak', () {
    Finder inStreak(Finder matching) => find.descendant(
      of: find.byKey(const Key('challenges-streak-card')),
      matching: matching,
    );

    testWidgets('0 says there is none yet', (tester) async {
      await _pump(tester, _data(overrides: {'streak': 0}));

      expect(inStreak(find.text('Streak')), findsOneWidget);
      expect(inStreak(find.text('No streak yet')), findsOneWidget);
      expect(find.textContaining('in a row'), findsNothing);
    });

    testWidgets('1 and more count the weeks', (tester) async {
      await _pump(tester, _data(overrides: {'streak': 1}));
      expect(inStreak(find.text('1 week in a row')), findsOneWidget);

      await _pump(tester, _data(overrides: {'streak': 4}));
      expect(inStreak(find.text('4 weeks in a row')), findsOneWidget);
      expect(inStreak(find.text('No streak yet')), findsNothing);
    });

    testWidgets('with fewer than two done it says what keeps it', (
      tester,
    ) async {
      await _pump(tester, _data());
      expect(
        inStreak(find.text('Finish 2 of the 3 every week to grow your streak')),
        findsOneWidget,
      );
      expect(find.text('Your streak is safe this week'), findsNothing);
    });

    testWidgets('with two done the streak is safe', (tester) async {
      await _pump(
        tester,
        _data(
          overrides: {
            'earned_count': 2,
            'challenges': [
              challengeJson('play_rounds', progress: 5, earned: true),
              challengeJson(
                'spot_impostor',
                progress: 2,
                target: 2,
                earned: true,
              ),
              challengeJson('different_players', target: 3),
            ],
          },
        ),
      );
      expect(
        inStreak(find.text('Your streak is safe this week')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('challenges-perfect-week')), findsNothing);
    });
  });

  testWidgets('a perfect week says so and when new ones come', (tester) async {
    await _pump(
      tester,
      ChallengesState(data: sampleChallengesFrom(perfectJson())),
    );

    final perfect = find.byKey(const Key('challenges-perfect-week'));
    expect(perfect, findsOneWidget);
    expect(
      find.descendant(
        of: perfect,
        matching: find.text('Perfect week! You finished all 3'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: perfect,
        matching: find.text('New challenges on Saturday'),
      ),
      findsOneWidget,
    );
    expect(find.text('Done'), findsNWidgets(3));
  });

  testWidgets('an unfinished week has no perfect week message', (tester) async {
    await _pump(tester, _data());
    expect(find.byKey(const Key('challenges-perfect-week')), findsNothing);
    expect(find.text('New challenges on Saturday'), findsNothing);
  });

  group('time left', () {
    Future<void> pumpLeft(WidgetTester tester, int seconds) =>
        _pump(tester, _data(overrides: {'ends_in_seconds': seconds}));

    Finder left() => find.byKey(const Key('challenges-time-left'));

    testWidgets('days when a full day remains', (tester) async {
      await pumpLeft(tester, 262800);
      expect(tester.widget<Text>(left()).data, '3 days left');
    });

    testWidgets('one day', (tester) async {
      await pumpLeft(tester, 86400);
      expect(tester.widget<Text>(left()).data, '1 day left');
    });

    testWidgets('hours below a day', (tester) async {
      await pumpLeft(tester, 7200 + 59);
      expect(tester.widget<Text>(left()).data, '2 hours left');
    });

    testWidgets('one hour', (tester) async {
      await pumpLeft(tester, 3600);
      expect(tester.widget<Text>(left()).data, '1 hour left');
    });

    testWidgets('less than an hour', (tester) async {
      await pumpLeft(tester, 3599);
      expect(tester.widget<Text>(left()).data, 'Less than an hour left');
      await pumpLeft(tester, 0);
      expect(tester.widget<Text>(left()).data, 'Less than an hour left');
    });
  });

  testWidgets('loading shows a spinner and no content', (tester) async {
    await _pump(tester, const ChallengesState(isLoading: true));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byKey(const Key('challenges-create-room')), findsNothing);
  });

  testWidgets('an error offers a retry', (tester) async {
    final cubit = await _pump(
      tester,
      const ChallengesState(loadError: AppErrorCode.network),
    );

    expect(find.byKey(const Key('challenges-error')), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pump();
    expect(cubit.loads, 1);
  });

  testWidgets('pull to refresh reloads', (tester) async {
    final cubit = await _pump(tester, _data(), size: const Size(800, 700));

    await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(cubit.loads, 1);
  });

  testWidgets('a failed refresh keeps the data and says so once', (
    tester,
  ) async {
    final cubit = await _pump(tester, _data(), size: const Size(800, 700));
    cubit.stateOnLoad = ChallengesState(
      data: sampleChallenges(),
      loadError: AppErrorCode.network,
    );

    await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Play 5 rounds'), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('the button opens the create room screen', (tester) async {
    await _pump(tester, _data());

    expect(find.text('Create a room and invite friends'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('challenges-create-room')));
    await tester.tap(find.byKey(const Key('challenges-create-room')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('page:${AppRoutes.createRoom}'), findsOneWidget);
  });

  testWidgets('says what was earned when the screen hears it first', (
    tester,
  ) async {
    final cubit = await _pump(tester, _data());
    expect(find.text('Challenge complete!'), findsNothing);

    cubit.setState(
      ChallengesState(
        data: sampleChallenges(),
        announcement: const ChallengeAnnouncement(
          id: 1,
          keys: [ChallengeKey.spotImpostor],
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Challenge complete!'), findsOneWidget);
  });

  testWidgets('does not announce on first build when nothing is new', (
    tester,
  ) async {
    await _pump(tester, _data());
    expect(find.byType(SnackBar), findsNothing);
  });

  for (final locale in const [Locale('en'), Locale('ar')]) {
    for (final state in {
      'progress': () => _data(),
      'perfect week': () =>
          ChallengesState(data: sampleChallengesFrom(perfectJson())),
      'no streak': () => _data(overrides: {'streak': 0}),
    }.entries) {
      testWidgets(
        'no overflow at 320 px and 1.3 text: ${state.key} in ${locale.languageCode}',
        (tester) async {
          await _pump(
            tester,
            state.value(),
            locale: locale,
            textScale: 1.3,
            size: const Size(320, 640),
          );

          expect(tester.takeException(), isNull);
          // Nothing pokes out sideways.
          for (final card
              in find
                  .byWidgetPredicate(
                    (w) =>
                        w.key.toString().contains('challenge') &&
                        w.key.toString().contains('card'),
                  )
                  .evaluate()) {
            final rect = tester.getRect(find.byWidget(card.widget));
            expect(rect.left, greaterThanOrEqualTo(0));
            expect(rect.right, lessThanOrEqualTo(320));
          }
        },
      );
    }
  }

  testWidgets('Arabic: sentences, no slash, numbers in their own card', (
    tester,
  ) async {
    await _pump(tester, _data(), locale: const Locale('ar'));

    expect(find.text('تحديات الأسبوع'), findsOneWidget);
    expect(_in('play_rounds', find.text('العب 5 جولات')), findsOneWidget);
    expect(_in('play_rounds', find.text('4 من 5')), findsOneWidget);
    expect(
      _in('spot_impostor', find.text('اكشف الإمبوستر مرتين')),
      findsOneWidget,
    );
    expect(_in('spot_impostor', find.text('تم')), findsOneWidget);
    expect(
      _in('different_players', find.text('العب مع 3 لاعبين مختلفين')),
      findsOneWidget,
    );
    expect(_in('different_players', find.text('0 من 3')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('challenges-time-left'))).data,
      'فاضل 3 أيام',
    );
    expect(find.text('اعمل غرفة وادعي أصحابك'), findsOneWidget);

    // A slash lets right-to-left text swap the two numbers of "4/5".
    for (final text in tester.widgetList<Text>(find.byType(Text))) {
      expect(text.data ?? '', isNot(contains('/')));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('Arabic plural forms of the streak', (tester) async {
    for (final entry in {
      1: 'أسبوع واحد',
      2: 'أسبوعين ورا بعض',
      3: '3 أسابيع ورا بعض',
      11: '11 أسبوع ورا بعض',
    }.entries) {
      await _pump(
        tester,
        _data(overrides: {'streak': entry.key}),
        locale: const Locale('ar'),
      );
      expect(find.text(entry.value), findsOneWidget, reason: '${entry.key}');
    }
  });
}

WeeklyChallenges sampleChallengesFrom(Map<String, Object?> json) =>
    sampleChallenges(overrides: json);
