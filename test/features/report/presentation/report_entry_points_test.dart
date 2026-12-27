import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/constants/game_constants.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/friends/domain/entities/friend_relation.dart';
import 'package:guess_party/features/game/presentation/views/game_over_view.dart';
import 'package:guess_party/features/report/presentation/player_reporting.dart';
import 'package:guess_party/features/room/domain/entities/room.dart';
import 'package:guess_party/features/room/domain/repositories/room_repository.dart';
import 'package:guess_party/features/room/presentation/cubit/room_cubit.dart';
import 'package:guess_party/features/room/presentation/views/waiting_room_view.dart';

import '../../../helpers/game_ui_helpers.dart';
import '../../../helpers/online_round_helpers.dart';
import '../../../helpers/report_fakes.dart';
import '../../friends/views/friends_view_fakes.dart';

class _RoomRepository implements RoomRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestRoomCubit extends RoomCubit {
  _TestRoomCubit() : super(repository: _RoomRepository());

  void setRoom(RoomState state) => emit(state);

  @override
  Future<void> setPlayerStatus({
    required String playerId,
    required bool isOnline,
  }) async {}

  @override
  Future<void> cleanUpStalePlayers({
    required String roomId,
    required int staleSeconds,
  }) async {}
}

Room _room(String gameMode) => Room(
  id: 'room-1',
  hostId: 'u1',
  category: 'movies',
  maxRounds: 3,
  currentRound: 0,
  roomCode: '123456',
  status: 'waiting',
  usedCharacterIds: const [],
  maxPlayers: 6,
  roundDuration: 60,
  gameMode: gameMode,
);

// Row ids and account ids differ on purpose.
Player _player(int n, {bool online = true, String? userId}) => Player(
  id: 'row-$n',
  roomId: 'room-1',
  userId: userId ?? 'u$n',
  username: 'Member $n',
  score: 0,
  isHost: n == 1,
  isOnline: online,
);

class _Setup {
  final reports = FakeReportRepository();
  final chat = FakeChatRepository();

  PlayerReporting get reporting =>
      PlayerReporting(reports: reports, chat: chat);
}

Finder _seatOptions(int n) => find.byKey(Key('seat-options-row-$n'));
Finder _gameOverOptions(int n) => find.byKey(Key('game-over-options-row-$n'));

Future<void> _pumpWaiting(
  WidgetTester tester,
  _Setup setup, {
  String gameMode = 'online',
  bool withReporting = true,
  List<Player>? players,
}) async {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final roomCubit = _TestRoomCubit();
  addTearDown(roomCubit.close);
  await tester.pumpWidget(
    gameTestApp(
      home: BlocProvider<RoomCubit>.value(
        value: roomCubit,
        child: WaitingRoomView(
          roomId: 'room-1',
          currentUserIdResolver: () => 'u1',
          reporting: withReporting ? setup.reporting : null,
        ),
      ),
    ),
  );
  roomCubit.setRoom(
    RoomDetailsLoaded(
      _room(gameMode),
      players: players ?? [_player(1), _player(2), _player(3, online: false)],
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _pumpGameOver(
  WidgetTester tester,
  _Setup setup, {
  String gameMode = GameConstants.gameModeOnline,
  FakeRoomFriendsCubit? friends,
  bool withReporting = true,
}) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final players = [for (var n = 1; n <= 6; n++) _player(n)];
  await tester.pumpWidget(
    gameTestApp(
      home: GameOverView(
        players: players,
        playerScores: {for (var n = 1; n <= 6; n++) 'row-$n': 70 - n * 10},
        roomId: 'room-1',
        gameMode: gameMode,
        currentUserId: 'u1',
        reporting: withReporting ? setup.reporting : null,
        createRoomFriendsCubit: friends == null ? null : () => friends,
      ),
    ),
  );
  // The background animates forever: never pumpAndSettle.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  setUpAll(loadGameFonts);

  group('waiting room', () {
    testWidgets('every other seat has a ⋮, offline ones too, mine has none', (
      tester,
    ) async {
      await _pumpWaiting(tester, _Setup());

      expect(_seatOptions(1), findsNothing);
      expect(_seatOptions(2), findsOneWidget);
      expect(_seatOptions(3), findsOneWidget);
    });

    testWidgets('the ⋮ is a 48x48 target labelled with the name', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pumpWaiting(tester, _Setup());

      final size = tester.getSize(_seatOptions(2));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
      expect(tester.getSemantics(_seatOptions(2)).label, contains('Member 2'));
      semantics.dispose();
    });

    testWidgets('Shared-Device Mode has no ⋮', (tester) async {
      await _pumpWaiting(tester, _Setup(), gameMode: 'local');

      expect(find.byType(InkResponse), findsNothing);
      expect(_seatOptions(2), findsNothing);
    });

    testWidgets('without reporting there is no ⋮', (tester) async {
      await _pumpWaiting(tester, _Setup(), withReporting: false);

      expect(_seatOptions(2), findsNothing);
    });

    testWidgets('someone without an account gets no ⋮', (tester) async {
      await _pumpWaiting(
        tester,
        _Setup(),
        players: [
          _player(1),
          _player(2, userId: ''),
        ],
      );

      expect(_seatOptions(2), findsNothing);
    });

    testWidgets('the ⋮ opens the sheet of that player; mute goes through '
        'set_player_muted', (tester) async {
      final setup = _Setup();
      await _pumpWaiting(tester, setup);

      await tester.tap(_seatOptions(2));
      await tester.pumpAndSettle();
      expect(find.textContaining('Member 2'), findsWidgets);
      await tester.tap(find.text('Mute messages'));
      await tester.pumpAndSettle();

      expect(setup.chat.muteCalls, ['row-2:true']);
      expect(find.text('Mute messages'), findsNothing);
    });

    testWidgets('a report from the waiting room names the player row', (
      tester,
    ) async {
      final setup = _Setup();
      await _pumpWaiting(tester, setup);

      await tester.tap(_seatOptions(3));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send a report'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Harassment or threats'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('report-send')));
      await tester.pumpAndSettle();

      expect(setup.reports.reports.single.playerId, 'row-3');
      expect(setup.reports.reports.single.messageId, isNull);
      expect(find.text('Report sent'), findsOneWidget);
    });
  });

  group('game over', () {
    FakeRoomFriendsCubit friends() => FakeRoomFriendsCubit(
      relations: {for (var n = 2; n <= 6; n++) 'row-$n': FriendRelation.none},
    );

    testWidgets('podium and list get a ⋮ for everyone but me', (tester) async {
      await _pumpGameOver(tester, _Setup(), friends: friends());

      expect(_gameOverOptions(1), findsNothing);
      for (var n = 2; n <= 6; n++) {
        expect(_gameOverOptions(n), findsOneWidget, reason: 'row-$n');
      }
      // The friend controls are still there next to them.
      expect(find.byKey(const Key('friend-control-add')), findsNWidgets(5));
    });

    testWidgets('each ⋮ is 48x48 and named after the player', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pumpGameOver(tester, _Setup(), friends: friends());

      for (var n = 2; n <= 6; n++) {
        final size = tester.getSize(_gameOverOptions(n));
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
        expect(
          tester.getSemantics(_gameOverOptions(n)).label,
          contains('Member $n'),
        );
      }
      semantics.dispose();
    });

    testWidgets('Shared-Device Mode has no ⋮', (tester) async {
      await _pumpGameOver(
        tester,
        _Setup(),
        gameMode: GameConstants.gameModeLocal,
      );

      expect(find.byType(InkResponse), findsNothing);
    });

    testWidgets('without reporting there is no ⋮', (tester) async {
      await _pumpGameOver(
        tester,
        _Setup(),
        friends: friends(),
        withReporting: false,
      );

      expect(_gameOverOptions(2), findsNothing);
    });

    testWidgets('a block ends the friendship, so the controls load again', (
      tester,
    ) async {
      final setup = _Setup();
      final cubit = friends();
      await _pumpGameOver(tester, setup, friends: cubit);
      expect(cubit.loads, 1);

      await tester.tap(_gameOverOptions(2));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Block'));
      await tester.pumpAndSettle();

      expect(setup.reports.blocks, ['row-2']);
      expect(cubit.loads, 2);
    });

    testWidgets('a refused block leaves the friend controls alone', (
      tester,
    ) async {
      final setup = _Setup()
        ..reports.blockFailure = AppErrorCode.featureUnavailable;
      final cubit = friends();
      await _pumpGameOver(tester, setup, friends: cubit);

      await tester.tap(_gameOverOptions(2));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Block'));
      await tester.pumpAndSettle();

      expect(cubit.loads, 1);
    });
  });
}
