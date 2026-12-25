import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/cups/presentation/cubit/cup_cubit.dart';
import 'package:guess_party/features/cups/presentation/views/cup_view.dart';

import '../../../helpers/game_ui_helpers.dart';
import '../../../helpers/recording_analytics.dart';
import '../cups_test_data.dart';
import '../cups_view_harness.dart';

class _Built {
  _Built(this.repository, this.cubit, this.router, this.shared, this.copied);
  final FakeCupsRepository repository;
  final CupCubit cubit;
  final GoRouter router;
  final List<String> shared;
  final List<String> copied;
}

Future<_Built> _pump(
  WidgetTester tester, {
  required FakeCupsRepository repository,
  bool load = true,
  bool pushed = true,
  Locale locale = const Locale('en'),
  double textScale = 1,
  ThemeData? theme,
  Size size = const Size(800, 2600),
}) async {
  useSize(tester, size);
  final shared = <String>[];
  final copied = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'Clipboard.setData') {
        copied.add((call.arguments as Map)['text'] as String);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );

  final analytics = RecordingAnalytics();
  final cubit = CupCubit(
    repository: repository,
    cupId: 'cup-1',
    analytics: analytics,
  );
  addTearDown(cubit.close);
  final router = GoRouter(
    initialLocation: pushed ? '/' : '/cups/cup-1',
    routes: [
      GoRoute(path: '/', builder: (_, __) => marker('home')),
      GoRoute(path: AppRoutes.arena, builder: (_, __) => marker('arena')),
      GoRoute(
        path: AppRoutes.cupTemplate,
        builder: (_, __) => BlocProvider<CupCubit>.value(
          value: cubit,
          child: Theme(
            data: theme ?? AppTheme.darkTheme,
            child: CupView(share: shared.add),
          ),
        ),
      ),
    ],
  );
  await tester.pumpWidget(
    routedApp(router, locale: locale, textScale: textScale),
  );
  if (pushed) unawaited(router.push('/cups/cup-1'));
  await settle(tester);
  if (load) unawaited(cubit.load());
  await settle(tester);
  return _Built(repository, cubit, router, shared, copied);
}

FakeCupsRepository _answering({Map<String, Object?>? json}) =>
    FakeCupsRepository()
      ..cup.answer = Right(
        json == null ? sampleCup() : sampleCup(overrides: json),
      );

const _leave = Key('cup-leave');

void main() {
  setUpAll(loadGameFonts);

  testWidgets('loading shows a spinner', (tester) async {
    await _pump(tester, repository: FakeCupsRepository());
    expect(find.byKey(const Key('cup-loading')), findsOneWidget);
  });

  testWidgets('a running cup: name, time left, games, standings', (
    tester,
  ) async {
    await _pump(tester, repository: _answering());

    expect(find.byKey(const Key('cup-name')), findsOneWidget);
    expect(find.text('Friday'), findsOneWidget);
    expect(find.text('1 day left'), findsOneWidget);
    expect(find.text('3 games'), findsWidgets);
    expect(find.text('Standings'), findsOneWidget);

    final podium = find.byKey(const Key('cup-podium'));
    expect(podium, findsOneWidget);
    final centre = tester.getCenter(podium).dx;
    expect(tester.getCenter(find.byKey(const Key('cup-member-m1'))).dx, centre);
    expect(
      tester.getCenter(find.byKey(const Key('cup-member-m2'))).dx,
      lessThan(centre),
    );
    expect(
      tester.getCenter(find.byKey(const Key('cup-member-m3'))).dx,
      greaterThan(centre),
    );

    expect(find.text('Omar'), findsOneWidget);
    for (final (id, points) in [('m1', '7'), ('m2', '5'), ('m3', '1')]) {
      final name = find.byKey(Key('cup-member-name-$id'));
      final score = find.byKey(Key('cup-member-points-$id'));
      expect(tester.widget<Text>(score).data, points);
      expect(
        tester.getBottomLeft(name).dy,
        lessThan(tester.getTopLeft(score).dy),
      );
    }
    expect(find.text('0 points'), findsOneWidget);
    // Not finished: no champion, no "finished".
    expect(find.byKey(const Key('cup-champions')), findsNothing);
    expect(find.byKey(const Key('cup-no-champion')), findsNothing);
    expect(find.text('Finished'), findsNothing);
  });

  testWidgets('remaining members keep their name and points together', (
    tester,
  ) async {
    await _pump(tester, repository: _answering());
    const id = 'm4';
    expectSameRow(
      tester,
      find.byKey(const Key('cup-member-name-$id')),
      find.byKey(const Key('cup-member-points-$id')),
      find.byKey(const Key('cup-member-$id')),
    );
    expect(find.text('0 points'), findsOneWidget);
  });

  testWidgets('fewer than three members show only the real standings', (
    tester,
  ) async {
    await _pump(
      tester,
      repository: _answering(
        json: {
          'members': [memberJson('a'), memberJson('b', place: 2, points: 5)],
        },
      ),
    );
    expect(find.byKey(const Key('cup-podium')), findsNothing);
    expect(
      find.text('The podium appears when the cup has at least 3 members.'),
      findsOneWidget,
    );
    expect(find.text('5 points'), findsOneWidget);
  });

  testWidgets('three ranked members with zero points have no podium', (
    tester,
  ) async {
    await _pump(
      tester,
      repository: _answering(
        json: {
          'members': [
            for (final id in ['a', 'b', 'c']) memberJson(id, points: 0),
          ],
        },
      ),
    );
    expect(find.byKey(const Key('cup-podium')), findsNothing);
    expect(find.text('0 points'), findsNWidgets(3));
  });

  testWidgets('me, the one who left and the deleted account are marked', (
    tester,
  ) async {
    await _pump(tester, repository: _answering());
    Finder inRow(String id, String text) => find.descendant(
      of: find.byKey(Key('cup-member-$id')),
      matching: find.text(text),
    );

    expect(inRow('m2', 'You'), findsOneWidget);
    expect(inRow('m1', 'You'), findsNothing);
    expect(inRow('m3', 'Left'), findsOneWidget);
    expect(inRow('m3', 'Sam'), findsOneWidget);
    expect(inRow('m1', 'Left'), findsNothing);

    // A deleted account is an anonymous line, without a place.
    expect(inRow('m4', 'Former player'), findsOneWidget);
    expect(inRow('m4', 'No games yet'), findsOneWidget);
    expect(find.byKey(const Key('cup-member-place-m4')), findsNothing);
    expect(inRow('m4', '0 points'), findsOneWidget);
  });

  testWidgets('shared places show the same number', (tester) async {
    await _pump(
      tester,
      repository: _answering(
        json: {
          'members': [
            memberJson('a', name: 'Ann', place: 1, points: 6),
            memberJson('b', name: 'Bob', place: 1, points: 6),
            memberJson('c', name: 'Cy', place: 3, points: 2),
          ],
        },
      ),
    );

    String place(String id) =>
        tester.widget<Text>(find.byKey(Key('cup-member-place-$id'))).data!;
    expect([place('a'), place('b'), place('c')], ['1', '1', '3']);
  });

  group('the code', () {
    testWidgets('is shown formatted, left to right', (tester) async {
      await _pump(tester, repository: _answering());
      expect(find.byKey(const Key('cup-code-card')), findsOneWidget);
      expect(find.text('ABCD-2345'), findsOneWidget);
      final direction = find.ancestor(
        of: find.byKey(const Key('cup-code-text')),
        matching: find.byType(Directionality),
      );
      expect(
        tester.widget<Directionality>(direction.first).textDirection,
        TextDirection.ltr,
      );
    });

    testWidgets('copy puts the formatted code on the clipboard', (
      tester,
    ) async {
      final built = await _pump(tester, repository: _answering());
      await tester.tap(find.byKey(const Key('cup-code-copy')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(built.copied, ['ABCD-2345']);
      expect(find.text('Code copied'), findsOneWidget);
    });

    testWidgets('share sends a message with the name and the code', (
      tester,
    ) async {
      final built = await _pump(tester, repository: _answering());
      await tester.tap(find.byKey(const Key('cup-code-share')));
      await tester.pump();

      expect(built.shared, [
        'Join my cup on Guess Party: \u2068Friday\u2069. '
            'The code is \u2066ABCD-2345\u2069.',
      ]);
    });

    testWidgets('a finished cup cannot be joined: no code card', (
      tester,
    ) async {
      await _pump(tester, repository: _answering(json: {'ends_in_seconds': 0}));
      expect(find.byKey(const Key('cup-code-card')), findsNothing);
      expect(find.text('ABCD-2345'), findsNothing);
    });
  });

  group('share standings', () {
    testWidgets('a plain message with every place and the code', (
      tester,
    ) async {
      final built = await _pump(tester, repository: _answering());
      await tester.tap(find.byKey(const Key('cup-share-standings')));
      await tester.pump();

      expect(built.shared, [
        [
          '\u2068Friday\u2069 standings',
          'Place 1: \u2068Omar\u2069, 7 points',
          'Place 2: \u2068Layla\u2069, 5 points',
          'Place 3: \u2068Sam\u2069, 1 point',
          'Join with the code \u2066ABCD-2345\u2069 on Guess Party.',
        ].join('\n'),
      ]);
      // Never "2 - 7" or "1/3".
      expect(built.shared.single, isNot(contains(' - ')));
      expect(built.shared.single, isNot(matches(RegExp(r'\d\s*[-/]\s*\d'))));
    });

    testWidgets('a name in the other script is isolated', (tester) async {
      final built = await _pump(
        tester,
        repository: _answering(
          json: {
            'name': 'كاس الجمعة',
            'members': [memberJson('a', name: 'أحمد Ali', place: 1)],
          },
        ),
      );
      await tester.tap(find.byKey(const Key('cup-share-standings')));
      await tester.pump();

      expect(built.shared.single, contains('\u2068أحمد Ali\u2069'));
      expect(built.shared.single, contains('\u2068كاس الجمعة\u2069'));
    });

    testWidgets('a finished cup shares no code', (tester) async {
      final built = await _pump(
        tester,
        repository: _answering(json: {'ends_in_seconds': 0}),
      );
      await tester.tap(find.byKey(const Key('cup-share-standings')));
      await tester.pump();

      expect(built.shared.single, isNot(contains('ABCD')));
      expect(built.shared.single, contains('Place 1'));
    });

    testWidgets('a deleted account with a place is "Former player"', (
      tester,
    ) async {
      final built = await _pump(
        tester,
        repository: _answering(
          json: {
            'members': [
              memberJson('a', name: null, avatar: null, place: 1, points: 3),
            ],
          },
        ),
      );
      await tester.tap(find.byKey(const Key('cup-share-standings')));
      await tester.pump();
      expect(built.shared.single, contains('\u2068Former player\u2069'));
    });

    testWidgets('a cup without games shares just its name and code', (
      tester,
    ) async {
      final built = await _pump(
        tester,
        repository: _answering(
          json: {
            'games': 0,
            'members': [memberJson('a', place: null, played: 0, points: 0)],
          },
        ),
      );
      await tester.tap(find.byKey(const Key('cup-share-standings')));
      await tester.pump();

      expect(built.shared.single.split('\n'), hasLength(2));
    });
  });

  group('a finished cup', () {
    testWidgets('one champion', (tester) async {
      await _pump(
        tester,
        repository: _answering(
          json: {
            'ends_in_seconds': 0,
            'members': [
              memberJson('a', name: 'Ann', place: 1, points: 9, champion: true),
              memberJson('b', name: 'Bob', place: 2, points: 5),
            ],
          },
        ),
      );

      expect(find.text('Finished'), findsOneWidget);
      expect(find.byKey(const Key('cup-champions')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('cup-champions')),
          matching: find.text('Champion'),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('cup-champion-a')), findsOneWidget);
      expect(find.byKey(const Key('cup-champion-b')), findsNothing);
      expect(find.byKey(const Key('cup-no-champion')), findsNothing);
      // The champion is marked in the standings too.
      expect(
        find.descendant(
          of: find.byKey(const Key('cup-member-a')),
          matching: find.text('Champion'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('shared champions are all named', (tester) async {
      await _pump(
        tester,
        repository: _answering(
          json: {
            'ends_in_seconds': 0,
            'members': [
              memberJson('a', name: 'Ann', place: 1, points: 9, champion: true),
              memberJson('b', name: 'Bob', place: 1, points: 9, champion: true),
              memberJson(
                'c',
                name: null,
                avatar: null,
                place: 1,
                points: 9,
                champion: true,
              ),
              memberJson('d', name: 'Dee', place: 4, points: 1),
            ],
          },
        ),
      );

      expect(
        find.descendant(
          of: find.byKey(const Key('cup-champions')),
          matching: find.text('Champions'),
        ),
        findsOneWidget,
      );
      for (final id in ['a', 'b', 'c']) {
        expect(find.byKey(Key('cup-champion-$id')), findsOneWidget);
      }
      expect(
        tester.widget<Text>(find.byKey(const Key('cup-champion-c'))).data,
        'Former player',
      );
      expect(find.byKey(const Key('cup-champion-d')), findsNothing);
    });

    testWidgets('no champion says why', (tester) async {
      await _pump(
        tester,
        repository: _answering(
          json: {
            'ends_in_seconds': 0,
            'games': 1,
            'members': [memberJson('a', place: 1, points: 3)],
          },
        ),
      );

      expect(find.byKey(const Key('cup-no-champion')), findsOneWidget);
      expect(
        find.text(
          'No champion this time: a cup needs at least 2 games and a '
          'player with points.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('cup-champions')), findsNothing);
    });
  });

  group('how it works', () {
    testWidgets('says rules 4 to 6 in plain words', (tester) async {
      await _pump(tester, repository: _answering());
      expect(find.text('How it works'), findsOneWidget);

      for (final part in [
        // Rule 4.
        'A game counts when it ends before the cup does and at least 3 cup '
            'members play at least 3 full rounds in it.',
        'A full round has at least 3 votes.',
        'Join the cup before the game starts, or that game will not count '
            'for you.',
        // Rule 5.
        'Cup members are ranked by their final score in the game.',
        'Place 1 gets 3 cup points, place 2 gets 2, place 3 gets 1, and '
            'everyone else gets 0.',
        'Equal scores share the higher place: two players tied for place 1 '
            'get 3 each, and the next player is in place 3.',
        'A final score of 0 gets 0 points.',
        // Rule 6.
        'Your best 5 cup games count, so missing an evening does not '
            'decide the cup.',
        'Players with the same total share the place. There is no '
            'tie-breaker.',
      ]) {
        expect(find.textContaining(part), findsOneWidget, reason: part);
      }
    });

    testWidgets('is also there in Arabic', (tester) async {
      await _pump(tester, repository: _answering(), locale: const Locale('ar'));
      expect(find.text('إزاي بيشتغل'), findsOneWidget);
      expect(find.textContaining('المركز 1 بياخد 3 نقط للكاس'), findsOneWidget);
      expect(find.textContaining('مفيش كسر تعادل'), findsOneWidget);
    });
  });

  group('leaving', () {
    Future<void> tapLeave(WidgetTester tester) async {
      await tester.tap(find.byKey(_leave));
      await settle(tester);
    }

    testWidgets('asks first and says the results stay', (tester) async {
      final built = await _pump(tester, repository: _answering());
      await tapLeave(tester);

      expect(find.text('Leave \u2068Friday\u2069?'), findsOneWidget);
      expect(
        find.text(
          'Results that are already recorded stay and still count. You can '
          'join again with the code while the cup runs.',
        ),
        findsOneWidget,
      );
      expect(built.repository.log, isNot(contains('leave:cup-1')));
    });

    testWidgets('cancel leaves nothing behind', (tester) async {
      final built = await _pump(tester, repository: _answering());
      await tapLeave(tester);
      await tester.tap(find.byKey(const Key('cup-leave-cancel')));
      await settle(tester);

      expect(built.repository.log, isNot(contains('leave:cup-1')));
      expect(find.byKey(const Key('cup-name')), findsOneWidget);
    });

    testWidgets('confirm leaves, says so and goes back', (tester) async {
      final repository = _answering()..leave.answer = const Right(null);
      await _pump(tester, repository: repository);
      await tapLeave(tester);
      await tester.tap(find.byKey(const Key('cup-leave-confirm')));
      await settle(tester);

      expect(repository.log, contains('leave:cup-1'));
      expect(find.text('home'), findsOneWidget);
      expect(find.text('You left the cup'), findsOneWidget);
    });

    testWidgets('without a page to go back to, it goes to the list', (
      tester,
    ) async {
      final repository = _answering()..leave.answer = const Right(null);
      await _pump(tester, repository: repository, pushed: false);
      await tapLeave(tester);
      await tester.tap(find.byKey(const Key('cup-leave-confirm')));
      await settle(tester);

      expect(find.text('arena'), findsOneWidget);
    });

    testWidgets('a failure says why and stays', (tester) async {
      final repository = _answering()
        ..leave.answer = failed(AppErrorCode.network);
      await _pump(tester, repository: repository);
      await tapLeave(tester);
      await tester.tap(find.byKey(const Key('cup-leave-confirm')));
      await settle(tester);

      expect(find.byKey(const Key('cup-name')), findsOneWidget);
      expect(find.text('You left the cup'), findsNothing);
      expect(find.byType(SnackBar), findsOneWidget);
    });

    testWidgets('the button waits while leaving: one call', (tester) async {
      final repository = _answering();
      final built = await _pump(tester, repository: repository);
      await tapLeave(tester);
      await tester.tap(find.byKey(const Key('cup-leave-confirm')));
      await tester.pump();

      expect(built.cubit.state.isLeaving, isTrue);
      await tester.tap(find.byKey(_leave), warnIfMissed: false);
      await tester.pump();
      expect(repository.log.where((l) => l.startsWith('leave')), hasLength(1));

      repository.leave.pending.single.complete(const Right(null));
      await settle(tester);
      expect(find.text('home'), findsOneWidget);
    });

    testWidgets('leaving the screen during the call is harmless', (
      tester,
    ) async {
      final repository = _answering();
      final built = await _pump(tester, repository: repository);
      await tapLeave(tester);
      await tester.tap(find.byKey(const Key('cup-leave-confirm')));
      await tester.pump();

      built.router.go('/');
      await settle(tester);
      repository.leave.pending.single.complete(const Right(null));
      await settle(tester);

      expect(tester.takeException(), isNull);
      expect(find.text('home'), findsOneWidget);
      expect(find.text('You left the cup'), findsNothing);
    });
  });

  group('errors', () {
    testWidgets('a cup that is not found has retry and go back', (
      tester,
    ) async {
      final repository = FakeCupsRepository()
        ..cup.answer = failed(AppErrorCode.cupNotFound);
      await _pump(tester, repository: repository);

      expect(find.byKey(const Key('cup-error')), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.text('Go Back'), findsOneWidget);

      repository.cup.answer = Right(sampleCup());
      await tester.tap(find.text('Retry'));
      await settle(tester);
      expect(find.byKey(const Key('cup-name')), findsOneWidget);

      expect(repository.cup.calls, 2);
    });

    testWidgets('go back leaves the screen', (tester) async {
      final repository = FakeCupsRepository()
        ..cup.answer = failed(AppErrorCode.network);
      await _pump(tester, repository: repository);
      await tester.tap(find.text('Go Back'));
      await settle(tester);
      expect(find.text('home'), findsOneWidget);
    });

    testWidgets('a failed refresh keeps the standings', (tester) async {
      final repository = _answering();
      await _pump(tester, repository: repository);

      repository.cup.answer = failed(AppErrorCode.network);
      await tester.fling(
        find.byKey(const Key('cup-name')),
        const Offset(0, 900),
        1000,
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));

      expect(find.byKey(const Key('cup-member-m1')), findsOneWidget);
      expect(find.byKey(const Key('cup-error')), findsNothing);
      expect(repository.cup.calls, 2);
    });
  });

  for (final locale in const [Locale('en'), Locale('ar')]) {
    for (final theme in [AppTheme.darkTheme, AppTheme.lightTheme]) {
      testWidgets(
        'podium fits at 320 × 640, ${locale.languageCode} ${theme.brightness.name}',
        (tester) async {
          await _pump(
            tester,
            repository: _answering(),
            locale: locale,
            theme: theme,
            size: const Size(320, 640),
            textScale: 1.3,
          );
          expect(find.byKey(const Key('cup-podium')), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  group('no overflow', () {
    final longName = 'N' * 24;
    final json = {
      'name': longName,
      'members': [
        memberJson('a', name: longName, place: 1, points: 15, champion: true),
        memberJson(
          'b',
          name: longName,
          place: 2,
          points: 10,
          isMe: true,
          active: false,
          played: 12,
        ),
        memberJson('c', name: null, avatar: null, place: null, played: 0),
      ],
    };
    for (final locale in [const Locale('en'), const Locale('ar')]) {
      for (final finished in [false, true]) {
        testWidgets('320 px, text scale 1.3, ${locale.languageCode}, '
            '${finished ? 'finished' : 'running'}', (tester) async {
          await _pump(
            tester,
            repository: _answering(
              json: {...json, if (finished) 'ends_in_seconds': 0},
            ),
            locale: locale,
            textScale: 1.3,
            size: const Size(320, 640),
          );

          expect(tester.takeException(), isNull);
          for (final id in ['a', 'b', 'c']) {
            expectSameRow(
              tester,
              find.byKey(Key('cup-member-name-$id')),
              find.byKey(Key('cup-member-points-$id')),
              find.byKey(Key('cup-member-$id')),
            );
          }
          // Every part of the page can be scrolled into view without errors.
          await tester.drag(
            find.byType(ListView).first,
            const Offset(0, -3000),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
