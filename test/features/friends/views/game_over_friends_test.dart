import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/constants/game_constants.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/friends/domain/entities/friend_relation.dart';
import 'package:guess_party/features/friends/presentation/cubit/room_friends_cubit.dart';
import 'package:guess_party/features/game/presentation/views/game_over_view.dart';
import 'package:guess_party/features/game/presentation/views/widgets/friend_add_control.dart';
import 'package:guess_party/features/game/presentation/views/widgets/game_over_ranking.dart';
import 'package:guess_party/features/game/presentation/views/widgets/leaderboard_list_widget.dart';

import '../../../helpers/game_ui_helpers.dart';
import 'friends_view_fakes.dart';

// Row ids and account ids differ on purpose: relations are keyed by row id.
Player _player(int n, {String? name}) => Player(
  id: 'p$n',
  roomId: 'room-1',
  userId: 'u$n',
  username: name ?? 'Player $n',
  score: 0,
  isHost: n == 1,
);

final _players = [for (var n = 1; n <= 6; n++) _player(n)];
final _scores = {for (var n = 1; n <= 6; n++) 'p$n': 70 - n * 10};

const _add = Key('friend-control-add');
const _accept = Key('friend-control-accept');
const _sent = Key('friend-control-sent');
const _friends = Key('friend-control-friends');

Future<void> _pump(
  WidgetTester tester, {
  RoomFriendsCubit Function()? factory,
  String gameMode = GameConstants.gameModeOnline,
  List<Player>? players,
  Locale locale = const Locale('en'),
  double textScale = 1,
  Size size = const Size(800, 2400),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    gameTestApp(
      locale: locale,
      textScale: textScale,
      home: GameOverView(
        players: players ?? _players,
        playerScores: _scores,
        roomId: 'room-1',
        gameMode: gameMode,
        currentUserId: 'u1',
        createRoomFriendsCubit: factory,
      ),
    ),
  );
  // The background animates forever: never pumpAndSettle.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

FakeRoomFriendsCubit _cubit() => FakeRoomFriendsCubit(
  relations: {
    'p2': FriendRelation.none,
    'p3': FriendRelation.incoming,
    'p4': FriendRelation.outgoing,
    'p5': FriendRelation.friends,
    'p6': FriendRelation.blocked,
  },
);

void main() {
  setUpAll(loadGameFonts);

  testWidgets('every relation shows the right control', (tester) async {
    final cubit = _cubit();
    await _pump(tester, factory: () => cubit);

    expect(cubit.loads, 1);
    // none -> add, incoming -> accept, outgoing -> sent, friends -> mark.
    expect(find.byKey(_add), findsOneWidget);
    expect(find.byKey(_accept), findsOneWidget);
    expect(find.byKey(_sent), findsOneWidget);
    expect(find.byKey(_friends), findsOneWidget);
    // Blocked, missing (me) and unknown: nothing, and nothing else is drawn.
    expect(find.byType(IconButton), findsNWidgets(3));

    // Outgoing is disabled.
    expect(tester.widget<IconButton>(find.byKey(_sent)).onPressed, isNull);
    expect(tester.widget<IconButton>(find.byKey(_add)).onPressed, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('labels name the player and the action', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester, factory: _cubit);

    expect(find.byTooltip('Add Player 2 as a friend'), findsOneWidget);
    expect(
      find.byTooltip('Accept friend request from Player 3'),
      findsOneWidget,
    );
    expect(find.byTooltip('Friend request sent'), findsOneWidget);
    expect(find.bySemanticsLabel('You are friends'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('tapping add sends the players row id, not the account id', (
    tester,
  ) async {
    final cubit = _cubit();
    await _pump(tester, factory: () => cubit);

    await tester.tap(find.byKey(_add));
    await tester.pump();
    await tester.tap(find.byKey(_accept));
    await tester.pump();

    expect(cubit.added, ['p2', 'p3']);
    expect(find.text('Request sent'), findsOneWidget);
  });

  testWidgets('a failed request shows a friendly snackbar', (tester) async {
    final cubit = _cubit()
      ..addResult = const Left(
        ServerFailure(
          'FRIEND_LIMIT_REACHED',
          code: AppErrorCode.friendLimitReached,
        ),
      );
    await _pump(tester, factory: () => cubit);

    await tester.tap(find.byKey(_add));
    await tester.pump();

    expect(
      find.text('The friends or requests limit is reached.'),
      findsOneWidget,
    );
    expect(find.textContaining('FRIEND_LIMIT_REACHED'), findsNothing);
  });

  testWidgets('without the factory nothing is shown', (tester) async {
    await _pump(tester);

    expect(find.byKey(_add), findsNothing);
    expect(find.byKey(_accept), findsNothing);
    expect(find.byKey(_sent), findsNothing);
    expect(find.byKey(_friends), findsNothing);
    expect(find.byType(IconButton), findsNothing);
    // The results and the way out are untouched.
    expect(find.byKey(const Key('game-over-home')), findsOneWidget);
    expect(find.text('Player 2'), findsWidgets);
  });

  testWidgets('Shared-Device Mode never builds the cubit or shows controls', (
    tester,
  ) async {
    var built = 0;
    await _pump(
      tester,
      gameMode: GameConstants.gameModeLocal,
      factory: () {
        built++;
        return _cubit();
      },
    );

    expect(built, 0);
    expect(find.byType(IconButton), findsNothing);
  });

  testWidgets('a cubit that fails to build leaves the results alone', (
    tester,
  ) async {
    await _pump(tester, factory: () => throw StateError('boom'));

    expect(tester.takeException(), isNull);
    expect(find.byType(IconButton), findsNothing);
    expect(find.byKey(const Key('game-over-home')), findsOneWidget);
  });

  testWidgets('a cubit whose load fails leaves the results alone', (
    tester,
  ) async {
    // The real cubit's stub throws on load().
    await _pump(
      tester,
      factory: () => RoomFriendsCubit(
        repository: UnusedFriendsRepository(),
        roomId: 'room-1',
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(IconButton), findsNothing);
    expect(find.byKey(const Key('game-over-home')), findsOneWidget);
  });

  testWidgets('the view closes its cubit', (tester) async {
    final cubit = _cubit();
    await _pump(tester, factory: () => cubit);
    expect(cubit.closed, isFalse);

    await tester.pumpWidget(const SizedBox());
    expect(cubit.closed, isTrue);
  });

  testWidgets('controls follow the relations as they change', (tester) async {
    final cubit = _cubit();
    await _pump(tester, factory: () => cubit);

    cubit.emit(
      RoomFriendsState(
        relations: {
          'p2': FriendRelation.outgoing,
          'p3': FriendRelation.friends,
          'p4': FriendRelation.none,
        },
        busyPlayerIds: const {},
      ),
    );
    await tester.pump();

    expect(find.byKey(_add), findsOneWidget);
    expect(find.byKey(_sent), findsOneWidget);
    expect(find.byKey(_friends), findsOneWidget);
    expect(find.byKey(_accept), findsNothing);
  });

  testWidgets('Arabic: labels are Arabic and the layout mirrors', (
    tester,
  ) async {
    await _pump(tester, factory: _cubit, locale: const Locale('ar'));

    expect(find.byTooltip('ضيف Player 2 كصاحب'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byKey(_add))),
      TextDirection.rtl,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('long names fit 320 px wide with the controls', (tester) async {
    final players = [
      for (var n = 1; n <= 6; n++)
        _player(n, name: 'A really long player name number $n'),
    ];
    await _pump(
      tester,
      factory: _cubit,
      players: players,
      size: const Size(320, 2400),
    );

    expect(tester.takeException(), isNull);
    expect(find.byKey(_add), findsOneWidget);
  });

  testWidgets('leaderboard rows with controls fit 320 px at 1.3 text scale', (
    tester,
  ) async {
    // The podium itself already overflows by 18 px at 1.3 scale without any
    // friend control (fixed-height bars), so the rows are checked on their own.
    tester.view.physicalSize = const Size(320, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final players = [
      for (var n = 4; n <= 6; n++)
        _player(n, name: 'A really long player name number $n'),
    ];
    await tester.pumpWidget(
      gameTestApp(
        textScale: 1.3,
        home: Scaffold(
          body: SingleChildScrollView(
            child: LeaderboardListWidget(
              standings: rankGameOverPlayers(players, _scores),
              currentUserId: null,
              reserveFriendControl: true,
              friendControlBuilder: (p) => FriendAddControl(
                name: p.username,
                relation: FriendRelation.none,
                busy: false,
                onPressed: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byKey(_add), findsNWidgets(3));
  });
}
