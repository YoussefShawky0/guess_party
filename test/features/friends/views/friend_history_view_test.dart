import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/features/friends/data/models/friend_history_model.dart';
import 'package:guess_party/features/friends/presentation/cubit/friend_history_cubit.dart';
import 'package:guess_party/features/friends/presentation/views/friend_history_view.dart';
import 'package:guess_party/features/season/presentation/cubit/season_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/game_ui_helpers.dart';
import '../../../helpers/season_fakes.dart';
import '../data/friend_history_test_data.dart';
import 'friends_view_fakes.dart';

class _FakeHistoryCubit extends FriendHistoryCubit {
  _FakeHistoryCubit(FriendHistoryState initial)
    : super(repository: UnusedFriendsRepository(), friendId: 'f1') {
    emit(initial);
  }

  int loads = 0;

  @override
  Future<void> load() async => loads++;
}

FriendHistoryState _data(Map<String, Object?> json) =>
    FriendHistoryState(history: FriendHistoryModel.fromJson(json));

Future<_FakeHistoryCubit> _pump(
  WidgetTester tester,
  FriendHistoryState state, {
  Locale locale = const Locale('en'),
  double textScale = 1,
  Size size = const Size(800, 3000),
  SeasonCubit? season,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = _FakeHistoryCubit(state);
  addTearDown(cubit.close);

  final router = testRouter(
    home: BlocProvider<FriendHistoryCubit>.value(
      value: cubit,
      child: const FriendHistoryView(myUserId: 'me'),
    ),
    pages: [
      AppRoutes.createRoom,
      AppRoutes.friends,
      AppRoutes.friendAlbumTemplate,
    ],
  );
  addTearDown(router.dispose);
  final app = routerApp(router, locale: locale, textScale: textScale);
  await tester.pumpWidget(
    season == null ? app : BlocProvider.value(value: season, child: app),
  );
  await tester.pump();
  return cubit;
}

Map<String, Object?> _single({Map<String, Object?> game = const {}}) =>
    historyJson(
      overrides: {
        'games': 1,
        'rounds': 3,
        'comparable_games': 1,
        'ahead_me': 1,
        'ahead_friend': 0,
        'level': 0,
        'recent': [recentJson(overrides: game)],
      },
    );

Map<String, Object?> _two() => historyJson(
  overrides: {
    'games': 2,
    'rounds': 5,
    'comparable_games': 1,
    'ahead_me': 1,
    'ahead_friend': 0,
    'level': 0,
    'recent': [
      recentJson(),
      recentJson(
        overrides: {
          'category': 'animals',
          'shared_rounds': 2,
          'comparable': false,
          'my_score': null,
          'friend_score': null,
        },
      ),
    ],
  },
);

String _text(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(Key(key))).data!;

void main() {
  setUpAll(loadGameFonts);

  testWidgets('the season album of the friend opens from here', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final season = await loadedSeason(
      FakeSeasonRepository.answering(seasonSnapshot()),
    );
    addTearDown(season.close);
    await _pump(tester, _data(historyJson()), season: season);

    await tester.tap(find.byKey(const Key('friend-album-link')));
    await tester.pumpAndSettle();

    expect(find.text('page:${AppRoutes.friendAlbumTemplate}'), findsOneWidget);
  });

  testWidgets('without seasons the page has no album row', (tester) async {
    await _pump(tester, _data(historyJson()));
    expect(find.byKey(const Key('friend-album-link')), findsNothing);
  });

  testWidgets('3 or more comparable games lead with the higher score', (
    tester,
  ) async {
    await _pump(tester, _data(historyJson()));

    expect(find.text('Who scored higher more often'), findsOneWidget);
    expect(find.text('You'), findsWidgets);
    expect(find.text('Bob'), findsWidgets);
    expect(_text(tester, 'friend-history-me-number'), '3');
    expect(_text(tester, 'friend-history-friend-number'), '2');
    expect(find.text('1 tied game'), findsOneWidget);
    expect(find.text('Your first game together'), findsNothing);
    expect(find.text('Your latest game together'), findsNothing);
    // The two numbers are separate widgets, never one string.
    expect(find.textContaining('3 - 2'), findsNothing);
    expect(find.byKey(const Key('friend-history-latest-facts')), findsNothing);
  });

  testWidgets('numbers line up when only the friend name wraps', (
    tester,
  ) async {
    await _pump(
      tester,
      _data(
        historyJson(
          overrides: {
            'friend': {
              'user_id': 'f1',
              'display_name': 'Mohamed Abo Eldahab7',
              'avatar_id': 'a05',
            },
          },
        ),
      ),
      textScale: 1.3,
      size: const Size(320, 3000),
    );

    double top(String key) => tester.getTopLeft(find.byKey(Key(key))).dy;
    expect(
      top('friend-history-me-number'),
      top('friend-history-friend-number'),
    );
  });

  testWidgets('a recent score sits next to its own name', (tester) async {
    await _pump(tester, _data(historyJson()));

    final you = tester.getRect(find.text('You').last);
    final mine = tester.getRect(find.text('40'));
    final friend = tester.getRect(find.text('Bob').last);
    expect(mine.left - you.right, lessThan(friend.left - mine.right));
  });

  testWidgets('no tied line when no game was level', (tester) async {
    await _pump(
      tester,
      _data(
        historyJson(
          overrides: {
            'comparable_games': 5,
            'ahead_me': 3,
            'ahead_friend': 2,
            'level': 0,
          },
        ),
      ),
    );
    expect(find.byKey(const Key('friend-history-tied')), findsNothing);
  });

  testWidgets('the first game leads with its scores and has no recent list', (
    tester,
  ) async {
    await _pump(tester, _data(_single()));

    expect(find.text('Your first game together'), findsOneWidget);
    expect(_text(tester, 'friend-history-me-number'), '40');
    expect(_text(tester, 'friend-history-friend-number'), '30');
    expect(find.text('Football Players'), findsOneWidget);
    expect(find.text('3 rounds'), findsOneWidget);
    expect(find.text('Recent games'), findsNothing);
    expect(find.text('Games together'), findsOneWidget);
    expect(find.text('Rounds together'), findsOneWidget);
  });

  testWidgets('a game against fewer comparable games shows the latest game', (
    tester,
  ) async {
    await _pump(tester, _data(_two()));

    expect(find.text('Your latest game together'), findsOneWidget);
    expect(find.text('Who scored higher more often'), findsNothing);
    expect(_text(tester, 'friend-history-me-number'), '40');
    expect(find.text('Recent games'), findsOneWidget);
    expect(find.text('Animals'), findsOneWidget);
    expect(find.text('2 rounds'), findsOneWidget);
  });

  testWidgets('a game with different rounds shows no scores', (tester) async {
    await _pump(
      tester,
      _data(
        _single(
          game: {'comparable': false, 'my_score': null, 'friend_score': null},
        ),
      ),
    );

    expect(find.byKey(const Key('friend-history-me-number')), findsNothing);
    expect(find.byKey(const Key('friend-history-friend-number')), findsNothing);
    expect(find.text('Different rounds played'), findsOneWidget);
  });

  testWidgets('a recent row that cannot be compared says so', (tester) async {
    await _pump(tester, _data(_two()));

    expect(find.text('Different rounds played'), findsOneWidget);
    // The comparable row shows both scores next to the names.
    expect(find.text('40'), findsNWidgets(2));
    expect(find.text('30'), findsNWidgets(2));
  });

  testWidgets('says how often I spotted the friend as the imposter', (
    tester,
  ) async {
    await _pump(tester, _data(historyJson()));

    final sentence = _textOf(tester, const Key('friend-history-identified'));
    expect(sentence, contains('You spotted'));
    expect(sentence, contains('Bob'));
    expect(sentence, contains('as the imposter 3 of 5 times'));
  });

  testWidgets('hides the impostor line when the friend never was one', (
    tester,
  ) async {
    await _pump(
      tester,
      _data(
        historyJson(overrides: {'identified': 0, 'friend_imposter_rounds': 0}),
      ),
    );
    expect(find.byKey(const Key('friend-history-identified')), findsNothing);
  });

  testWidgets('shows totals', (tester) async {
    await _pump(tester, _data(historyJson()));
    expect(
      find.descendant(
        of: find.byKey(const Key('friend-history-games')),
        matching: find.text('7'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('friend-history-rounds')),
        matching: find.text('24'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('empty history invites to create a room', (tester) async {
    await _pump(tester, _data(emptyHistoryJson()));

    expect(find.byKey(const Key('friend-history-empty')), findsOneWidget);
    expect(
      find.text("You haven't finished an online round together yet"),
      findsOneWidget,
    );
    expect(find.text('Games together'), findsNothing);
    expect(find.text('Play together again'), findsNothing);

    await tester.tap(find.byKey(const Key('friend-history-create-room')));
    await tester.pumpAndSettle();
    expect(find.text('page:${AppRoutes.createRoom}'), findsOneWidget);
  });

  testWidgets('"Play together again" opens create room', (tester) async {
    await _pump(tester, _data(historyJson()));

    await tester.tap(find.byKey(const Key('friend-history-play')));
    await tester.pumpAndSettle();
    expect(find.text('page:${AppRoutes.createRoom}'), findsOneWidget);
  });

  testWidgets('shows a spinner while loading', (tester) async {
    await _pump(tester, const FriendHistoryState(isLoading: true));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('an error offers a retry', (tester) async {
    final cubit = await _pump(
      tester,
      const FriendHistoryState(loadError: AppErrorCode.network),
    );

    expect(find.byKey(const Key('friend-history-error')), findsOneWidget);
    await tester.tap(find.text('Retry'));
    expect(cubit.loads, 1);
  });

  testWidgets('NOT_FRIENDS says so, without a retry, and goes back', (
    tester,
  ) async {
    await _pump(
      tester,
      const FriendHistoryState(loadError: AppErrorCode.notFriends),
    );

    expect(find.text("This history isn't available"), findsOneWidget);
    expect(find.text('Retry'), findsNothing);

    await tester.tap(find.text('Go Back'));
    await tester.pumpAndSettle();
    expect(find.text('page:${AppRoutes.friends}'), findsOneWidget);
  });

  testWidgets('pull to refresh reloads', (tester) async {
    final cubit = await _pump(
      tester,
      _data(historyJson()),
      size: const Size(800, 800),
    );

    await tester.drag(
      find.byKey(const Key('friend-history-headline')),
      const Offset(0, 500),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(cubit.loads, 1);
  });

  testWidgets('Arabic uses the Arabic words', (tester) async {
    await _pump(tester, _data(historyJson()), locale: const Locale('ar'));

    expect(find.text('إنت'), findsWidgets);
    expect(find.text('مين كسب التاني أكتر؟'), findsOneWidget);
    expect(find.text('جيمات سوا'), findsOneWidget);
    expect(find.text('لاعيبة الكورة'), findsOneWidget);
    expect(
      _textOf(tester, const Key('friend-history-identified')),
      contains('3 من 5 مرات'),
    );
  });

  test('the long test name has 20 characters', () {
    expect('Ahmed مصطفى Ali 1234'.length, 20);
  });

  group('fits 320 px wide at text scale 1.3', () {
    const longName = 'Ahmed مصطفى Ali 1234'; // 20 characters, two scripts

    final big = historyJson(
      overrides: {
        'friend': {
          'user_id': 'f1',
          'display_name': longName,
          'avatar_id': null,
        },
        'games': 999,
        'rounds': 999,
        'comparable_games': 777,
        'ahead_me': 123,
        'ahead_friend': 456,
        'level': 198,
        'identified': 111,
        'friend_imposter_rounds': 222,
        'recent': [
          recentJson(overrides: {'my_score': 999, 'friend_score': 100}),
          recentJson(
            overrides: {
              'comparable': false,
              'my_score': null,
              'friend_score': null,
              'category': 'fruits_vegetables',
            },
          ),
          recentJson(overrides: {'category': 'made_up_category'}),
        ],
      },
    );
    final latest = historyJson(
      overrides: {
        'friend': {
          'user_id': 'f1',
          'display_name': longName,
          'avatar_id': null,
        },
        'games': 2,
        'rounds': 999,
        'comparable_games': 2,
        'ahead_me': 1,
        'ahead_friend': 1,
        'level': 0,
        'recent': [
          recentJson(overrides: {'my_score': 999, 'friend_score': 100}),
          recentJson(overrides: {'my_score': 123, 'friend_score': 456}),
        ],
      },
    );
    final empty = {
      ...emptyHistoryJson(),
      'friend': {'user_id': 'f1', 'display_name': longName, 'avatar_id': null},
    };

    for (final locale in const [Locale('en'), Locale('ar')]) {
      final cases = {
        'higher score': big,
        'latest game': latest,
        'empty': empty,
      };
      for (final entry in cases.entries) {
        testWidgets('${locale.languageCode}: ${entry.key}', (tester) async {
          await _pump(
            tester,
            _data(entry.value),
            locale: locale,
            textScale: 1.3,
            size: const Size(320, 3000),
          );
          expect(tester.takeException(), isNull);
          expect(find.textContaining('Ahmed'), findsWidgets);
        });
      }
    }

    for (final locale in const [Locale('en'), Locale('ar')]) {
      testWidgets('${locale.languageCode}: error and unavailable', (
        tester,
      ) async {
        for (final code in [AppErrorCode.network, AppErrorCode.notFriends]) {
          await _pump(
            tester,
            FriendHistoryState(loadError: code),
            locale: locale,
            textScale: 1.3,
            size: const Size(320, 640),
          );
          expect(tester.takeException(), isNull);
        }
      });
    }
  });
}

/// All text of a widget with a `Text` below it, joined.
String _textOf(WidgetTester tester, Key key) => tester
    .widgetList<Text>(
      find.descendant(of: find.byKey(key), matching: find.byType(Text)),
    )
    .map((text) => text.data ?? '')
    .join();
