import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/features/cups/presentation/cubit/cups_cubit.dart';
import 'package:guess_party/features/cups/presentation/views/cups_view.dart';

import 'package:guess_party/shared/design/game_button.dart';

import '../../../helpers/game_ui_helpers.dart';
import '../../../helpers/recording_analytics.dart';
import '../cups_test_data.dart';
import '../cups_view_harness.dart';

class _Built {
  _Built(this.repository, this.cubit, this.router);
  final FakeCupsRepository repository;
  final CupsCubit cubit;
  final GoRouter router;
}

Future<_Built> _pump(
  WidgetTester tester, {
  required FakeCupsRepository repository,
  bool load = true,
  Locale locale = const Locale('en'),
  double textScale = 1,
  Size size = const Size(800, 1600),
  RecordingAnalytics? analytics,
}) async {
  useSize(tester, size);
  final cubit = CupsCubit(
    repository: repository,
    analytics: analytics ?? RecordingAnalytics(),
  );
  addTearDown(cubit.close);
  final router = GoRouter(
    initialLocation: AppRoutes.cups,
    routes: [
      GoRoute(
        path: AppRoutes.cups,
        builder: (_, __) => BlocProvider<CupsCubit>.value(
          value: cubit,
          child: const CupsView(),
        ),
      ),
      GoRoute(
        path: AppRoutes.cupTemplate,
        builder: (_, state) => marker('cup:${state.pathParameters['cupId']}'),
      ),
    ],
  );
  await tester.pumpWidget(
    routedApp(router, locale: locale, textScale: textScale),
  );
  if (load) unawaited(cubit.load());
  await settle(tester);
  return _Built(repository, cubit, router);
}

FakeCupsRepository _answering({
  List<Map<String, Object?>>? running,
  List<Map<String, Object?>>? finished,
}) => FakeCupsRepository()
  ..myCups.answer = Right(sampleMyCups(running: running, finished: finished));

const _create = Key('cups-create');
const _join = Key('cups-join');

void main() {
  setUpAll(loadGameFonts);

  testWidgets('loading shows a spinner and the two buttons already', (
    tester,
  ) async {
    final repository = FakeCupsRepository();
    await _pump(tester, repository: repository);

    expect(find.byKey(const Key('cups-loading')), findsOneWidget);
    expect(find.text('Create a cup'), findsOneWidget);
    expect(find.text('Join with a code'), findsOneWidget);
  });

  testWidgets('no cups: an empty state, buttons still there', (tester) async {
    await _pump(
      tester,
      repository: _answering(running: [], finished: []),
    );

    expect(find.byKey(const Key('cups-empty')), findsOneWidget);
    expect(find.text('No cups yet'), findsOneWidget);
    expect(find.byKey(_create), findsOneWidget);
    expect(find.byKey(_join), findsOneWidget);
    expect(find.text('Running cups'), findsNothing);
  });

  testWidgets('running and finished cups with their numbers', (tester) async {
    await _pump(
      tester,
      repository: _answering(
        running: [
          cupSummaryJson(),
          cupSummaryJson(
            overrides: {
              'id': 'cup-2',
              'name': 'Saturday',
              'members': 1,
              'games': 0,
              'place': null,
              'ends_in_seconds': 7200,
            },
          ),
        ],
        finished: [
          cupSummaryJson(
            overrides: {
              'id': 'cup-3',
              'name': 'Old cup',
              'ends_in_seconds': 0,
              'champion': true,
              'place': 1,
            },
          ),
          cupSummaryJson(
            overrides: {'id': 'cup-4', 'name': 'Older', 'ends_in_seconds': 0},
          ),
        ],
      ),
    );

    expect(find.text('Running cups'), findsOneWidget);
    expect(find.text('Finished cups'), findsOneWidget);
    expect(find.byKey(const Key('cups-empty')), findsNothing);

    final first = find.byKey(const Key('cup-card-cup-1'));
    for (final text in ['Friday', '6 members', '3 games', '1 day left']) {
      expect(
        find.descendant(of: first, matching: find.text(text)),
        findsOneWidget,
        reason: text,
      );
    }
    expect(find.byKey(const Key('cup-card-place-cup-1')), findsOneWidget);
    expect(find.text('Place 2'), findsNWidgets(2));

    final second = find.byKey(const Key('cup-card-cup-2'));
    for (final text in ['1 member', 'No games yet', '2 hours left']) {
      expect(
        find.descendant(of: second, matching: find.text(text)),
        findsOneWidget,
        reason: text,
      );
    }
    // No games: no place.
    expect(find.byKey(const Key('cup-card-place-cup-2')), findsNothing);

    final third = find.byKey(const Key('cup-card-cup-3'));
    expect(
      find.descendant(of: third, matching: find.text('Finished')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('cup-card-champion-cup-3')), findsOneWidget);
    expect(find.text('Champion'), findsOneWidget);
    // Finished and not champion: its place.
    expect(find.byKey(const Key('cup-card-place-cup-4')), findsOneWidget);

    // Running cups come before finished ones, in the server's order.
    expect(tester.getTopLeft(first).dy < tester.getTopLeft(second).dy, isTrue);
    expect(tester.getTopLeft(second).dy < tester.getTopLeft(third).dy, isTrue);
  });

  testWidgets('the buttons do not move when the list arrives', (tester) async {
    final repository = FakeCupsRepository();
    final built = await _pump(tester, repository: repository);
    final create = tester.getTopLeft(find.byKey(_create));
    final join = tester.getTopLeft(find.byKey(_join));

    repository.myCups.pending.single.complete(Right(sampleMyCups()));
    await settle(tester);

    expect(find.byKey(const Key('cup-card-cup-1')), findsOneWidget);
    expect(tester.getTopLeft(find.byKey(_create)), create);
    expect(tester.getTopLeft(find.byKey(_join)), join);
    expect(built.cubit.state.data, isNotNull);
  });

  testWidgets('a failed load shows the error, retry loads again', (
    tester,
  ) async {
    final repository = FakeCupsRepository()
      ..myCups.answer = failed(AppErrorCode.network);
    await _pump(tester, repository: repository);

    expect(find.byKey(const Key('cups-error')), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    // Creating and joining work without the list.
    expect(find.byKey(_create), findsOneWidget);

    repository.myCups.answer = Right(sampleMyCups());
    await tester.tap(find.text('Retry'));
    await settle(tester);

    expect(find.byKey(const Key('cups-error')), findsNothing);
    expect(find.byKey(const Key('cup-card-cup-1')), findsOneWidget);
    expect(repository.myCups.calls, 2);
  });

  testWidgets('a card opens the cup and the list reloads when coming back', (
    tester,
  ) async {
    final repository = _answering();
    final built = await _pump(tester, repository: repository);
    expect(repository.myCups.calls, 1);

    await tester.tap(find.byKey(const Key('cup-card-cup-1')));
    await settle(tester);
    expect(find.text('cup:cup-1'), findsOneWidget);

    built.router.pop();
    await settle(tester);

    expect(find.byKey(const Key('cup-card-cup-1')), findsOneWidget);
    expect(repository.myCups.calls, 2);
  });

  group('create a cup', () {
    Future<void> open(WidgetTester tester) async {
      await tester.tap(find.byKey(_create));
      await settle(tester);
    }

    Future<void> type(WidgetTester tester, String text) async {
      await tester.enterText(find.byKey(const Key('cup-create-field')), text);
      await tester.pump();
    }

    bool enabled(WidgetTester tester) =>
        tester
            .widget<GameButton>(find.byKey(const Key('cup-create-submit')))
            .onPressed !=
        null;

    testWidgets('the button needs 2 to 24 characters once trimmed', (
      tester,
    ) async {
      await _pump(tester, repository: _answering());
      await open(tester);
      expect(find.text('Cup name'), findsOneWidget);
      expect(
        find.text('2 to 24 characters. The cup runs for 14 days.'),
        findsOneWidget,
      );

      Future<bool> enabledFor(String text) async {
        await type(tester, text);
        return enabled(tester);
      }

      expect(await enabledFor(''), isFalse);
      expect(await enabledFor('a'), isFalse);
      expect(await enabledFor('   a   '), isFalse);
      expect(await enabledFor('ab'), isTrue);
      expect(await enabledFor('a' * 24), isTrue);
      expect(await enabledFor('a' * 25), isFalse);
      // Spaces around do not count.
      expect(await enabledFor('  ${'a' * 24}  '), isTrue);
      // The length is counted in characters, not in bytes: Arabic and emoji.
      expect(await enabledFor('كاس الجمعة'), isTrue);
      expect(await enabledFor('🏆🏆'), isTrue);
    });

    testWidgets('too long says why, in the sheet', (tester) async {
      await _pump(tester, repository: _answering());
      await open(tester);
      await type(tester, 'a' * 30);

      expect(find.text('A cup name needs 2 to 24 characters.'), findsOneWidget);
    });

    testWidgets('control characters cannot be typed', (tester) async {
      final repository = _answering()..create.answer = const Right('new-cup');
      await _pump(tester, repository: repository);
      await open(tester);
      await type(tester, 'Fri\u0007day\u0000');
      await tester.tap(find.byKey(const Key('cup-create-submit')));
      await settle(tester);

      expect(repository.log, contains('create:Friday'));
    });

    testWidgets('success closes the sheet, sends the trimmed name, opens it', (
      tester,
    ) async {
      final analytics = RecordingAnalytics();
      final repository = _answering()..create.answer = const Right('new-cup');
      await _pump(tester, repository: repository, analytics: analytics);
      await open(tester);
      await type(tester, '  Friday  ');
      await tester.tap(find.byKey(const Key('cup-create-submit')));
      await settle(tester);

      expect(repository.log, contains('create:Friday'));
      expect(find.byKey(const Key('cup-create-field')), findsNothing);
      expect(find.text('cup:new-cup'), findsOneWidget);
      expect(analytics.names, ['cup_created']);
    });

    testWidgets('a failure stays in the sheet with a friendly message', (
      tester,
    ) async {
      final repository = _answering()
        ..create.answer = failed(AppErrorCode.cupLimitReached);
      await _pump(tester, repository: repository);
      await open(tester);
      await type(tester, 'Friday');
      await tester.tap(find.byKey(const Key('cup-create-submit')));
      await settle(tester);

      expect(find.byKey(const Key('cup-create-error')), findsOneWidget);
      expect(
        find.text(
          'You are in 5 running cups already. Leave one or wait for one to end.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('cup-create-field')), findsOneWidget);
      // The text stays so it can be fixed, and typing clears the message.
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('cup-create-field')))
            .controller!
            .text,
        'Friday',
      );
      await type(tester, 'Friday 2');
      expect(find.byKey(const Key('cup-create-error')), findsNothing);
    });

    testWidgets('the server\'s name error has its own text', (tester) async {
      final repository = _answering()
        ..create.answer = failed(AppErrorCode.invalidCupName);
      await _pump(tester, repository: repository);
      await open(tester);
      await type(tester, 'ab');
      await tester.tap(find.byKey(const Key('cup-create-submit')));
      await settle(tester);

      expect(find.text('A cup name needs 2 to 24 characters.'), findsOneWidget);
    });

    testWidgets('two quick taps make one cup', (tester) async {
      final repository = _answering();
      await _pump(tester, repository: repository);
      await open(tester);
      await type(tester, 'Friday');

      final submit = find.byKey(const Key('cup-create-submit'));
      await tester.tap(submit);
      await tester.pump();
      await tester.tap(submit, warnIfMissed: false);
      await tester.pump();

      expect(repository.log.where((l) => l.startsWith('create')), hasLength(1));

      repository.create.pending.single.complete(const Right('new-cup'));
      await settle(tester);
      expect(find.text('cup:new-cup'), findsOneWidget);
    });

    testWidgets('closing the sheet during the call is harmless', (
      tester,
    ) async {
      final repository = _answering();
      await _pump(tester, repository: repository);
      await open(tester);
      await type(tester, 'Friday');
      await tester.tap(find.byKey(const Key('cup-create-submit')));
      await tester.pump();

      // Dismiss by tapping the barrier.
      await tester.tapAt(const Offset(10, 10));
      await settle(tester);
      expect(find.byKey(const Key('cup-create-field')), findsNothing);

      repository.create.pending.single.complete(const Right('new-cup'));
      await settle(tester);

      expect(tester.takeException(), isNull);
    });
  });

  group('join with a code', () {
    Future<void> open(WidgetTester tester) async {
      await tester.tap(find.byKey(_join));
      await settle(tester);
    }

    testWidgets('sends the code as typed (the server normalises it)', (
      tester,
    ) async {
      final analytics = RecordingAnalytics();
      final repository = _answering()..join.answer = const Right('joined');
      await _pump(tester, repository: repository, analytics: analytics);
      await open(tester);
      expect(find.text('Cup code'), findsOneWidget);

      final submit = find.byKey(const Key('cup-join-submit'));
      // Nothing to send yet.
      await tester.enterText(find.byKey(const Key('cup-join-field')), '   ');
      await tester.pump();
      await tester.tap(submit, warnIfMissed: false);
      await tester.pump();
      expect(repository.log.where((l) => l.startsWith('join')), isEmpty);

      await tester.enterText(
        find.byKey(const Key('cup-join-field')),
        ' abcd-2345 ',
      );
      await tester.pump();
      await tester.tap(submit);
      await settle(tester);

      expect(repository.log, contains('join:abcd-2345'));
      expect(find.text('cup:joined'), findsOneWidget);
      expect(analytics.names, ['cup_joined']);
    });

    testWidgets('a code copied out of a shared message still works', (
      tester,
    ) async {
      // The shared text isolates the code with direction marks, which come
      // along when it is copied.
      final repository = _answering()..join.answer = const Right('joined');
      await _pump(tester, repository: repository);
      await open(tester);
      await tester.enterText(
        find.byKey(const Key('cup-join-field')),
        '\u2066ABCD-2345\u2069\u200F ',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('cup-join-submit')));
      await settle(tester);

      expect(repository.log, contains('join:ABCD-2345'));
      expect(find.text('cup:joined'), findsOneWidget);
    });

    testWidgets('only direction marks is nothing to send', (tester) async {
      final repository = _answering();
      await _pump(tester, repository: repository);
      await open(tester);
      await tester.enterText(
        find.byKey(const Key('cup-join-field')),
        '\u2066\u2069 ',
      );
      await tester.pump();
      await tester.tap(
        find.byKey(const Key('cup-join-submit')),
        warnIfMissed: false,
      );
      await tester.pump();

      expect(repository.log.where((l) => l.startsWith('join')), isEmpty);
    });

    testWidgets('one answer for unknown, ended and left cups', (tester) async {
      final repository = _answering()
        ..join.answer = failed(AppErrorCode.cupNotFound);
      await _pump(tester, repository: repository);
      await open(tester);
      await tester.enterText(
        find.byKey(const Key('cup-join-field')),
        'ABCD2345',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('cup-join-submit')));
      await settle(tester);

      expect(find.byKey(const Key('cup-join-error')), findsOneWidget);
      expect(
        find.text(
          'We could not find this cup. The code may be wrong, the cup may '
          'have ended, or you may have left it.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('a full cup says so', (tester) async {
      final repository = _answering()
        ..join.answer = failed(AppErrorCode.cupFull);
      await _pump(tester, repository: repository);
      await open(tester);
      await tester.enterText(
        find.byKey(const Key('cup-join-field')),
        'ABCD2345',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('cup-join-submit')));
      await settle(tester);

      expect(find.text('This cup already has 12 members.'), findsOneWidget);
    });
  });

  testWidgets('everything reads in Arabic', (tester) async {
    await _pump(tester, repository: _answering(), locale: const Locale('ar'));

    expect(find.text('الكاسات'), findsOneWidget);
    expect(find.text('اعمل كاس'), findsOneWidget);
    expect(find.text('انضم بكود'), findsOneWidget);
    expect(find.text('الكاسات الشغالة'), findsOneWidget);
    expect(find.text('المركز 2'), findsOneWidget);
  });

  testWidgets('a failed refresh keeps the list and says so', (tester) async {
    final repository = _answering();
    await _pump(tester, repository: repository);

    repository.myCups.answer = failed(AppErrorCode.network);
    await tester.fling(find.byType(ListView).first, const Offset(0, 400), 1000);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    expect(find.byKey(const Key('cup-card-cup-1')), findsOneWidget);
    expect(repository.myCups.calls, 2);
    expect(find.byKey(const Key('cups-error')), findsNothing);
  });

  group('no overflow', () {
    final locales = [const Locale('en'), const Locale('ar')];
    final longName = 'N' * 24;
    for (final locale in locales) {
      testWidgets('list at 320 px, text scale 1.3, ${locale.languageCode}', (
        tester,
      ) async {
        await _pump(
          tester,
          repository: _answering(
            running: [
              cupSummaryJson(overrides: {'name': longName, 'members': 12}),
            ],
            finished: [
              cupSummaryJson(
                overrides: {
                  'id': 'cup-3',
                  'name': longName,
                  'ends_in_seconds': 0,
                  'champion': true,
                },
              ),
            ],
          ),
          locale: locale,
          textScale: 1.3,
          size: const Size(320, 700),
        );

        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('cup-card-cup-1')), findsOneWidget);
      });

      testWidgets('sheets at 320 px, text scale 1.3, ${locale.languageCode}', (
        tester,
      ) async {
        await _pump(
          tester,
          repository: _answering(),
          locale: locale,
          textScale: 1.3,
          size: const Size(320, 700),
        );
        for (final key in [_create, _join]) {
          await tester.tap(find.byKey(key));
          await settle(tester);
          await tester.enterText(find.byType(TextField), 'N' * 30);
          await tester.pump();
          expect(tester.takeException(), isNull);
          await tester.tapAt(const Offset(10, 10));
          await settle(tester);
        }
      });
    }
  });
}
