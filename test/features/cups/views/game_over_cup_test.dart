import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/game_constants.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/cups/presentation/cubit/game_over_cup_cubit.dart';
import 'package:guess_party/features/game/presentation/views/game_over_view.dart';
import 'package:guess_party/features/room/domain/entities/rematch_seed.dart';
import 'package:guess_party/features/room/domain/entities/room.dart';
import 'package:guess_party/features/room/domain/repositories/room_repository.dart';

import '../../../helpers/game_ui_helpers.dart';
import '../cups_test_data.dart';
import '../cups_view_harness.dart';

Player _player(String id, String user, String name, {bool host = false}) =>
    Player(
      id: id,
      roomId: 'room',
      userId: user,
      username: name,
      score: 0,
      isHost: host,
    );

final _players = [
  _player('p1', 'u1', 'Sam', host: true),
  _player('p2', 'u2', 'Guest'),
];

class _RoomRepository implements RoomRepository {
  _RoomRepository(this.gameMode);

  final String gameMode;

  @override
  ResultFuture<Room> getRoomDetails({required String roomId}) async => Right(
    Room(
      id: roomId,
      hostId: 'u1',
      category: 'movies',
      maxRounds: 3,
      currentRound: 3,
      roomCode: '123456',
      status: 'finished',
      usedCharacterIds: const [],
      maxPlayers: 6,
      roundDuration: 60,
      gameMode: gameMode,
    ),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Built {
  _Built(this.repository, this.extras);
  final FakeCupsRepository repository;
  late final GoRouter router;
  final List<Object?> extras;
  final cubits = <GameOverCupCubit>[];
  int factoryCalls = 0;
}

Future<_Built> _pump(
  WidgetTester tester, {
  required FakeCupsRepository repository,
  String gameMode = GameConstants.gameModeOnline,
  String userId = 'u1',
  bool withFactory = true,
  bool throwingFactory = false,
  List<Player>? players,
  Locale locale = const Locale('en'),
  double textScale = 1,
  Size size = const Size(800, 2000),
}) async {
  useSize(tester, size);
  final extras = <Object?>[];
  final built = _Built(repository, extras);
  final router = built.router = GoRouter(
    initialLocation: '/over',
    routes: [
      GoRoute(
        path: '/over',
        builder: (_, __) => GameOverView(
          players: players ?? _players,
          playerScores: const {'p1': 3, 'p2': 1},
          roomId: 'room',
          gameMode: gameMode,
          currentUserId: userId,
          roomRepository: _RoomRepository(gameMode),
          createGameOverCupCubit: withFactory
              ? () {
                  built.factoryCalls++;
                  if (throwingFactory) throw StateError('boom');
                  final cubit = GameOverCupCubit(
                    repository: repository,
                    roomId: 'room',
                  );
                  built.cubits.add(cubit);
                  return cubit;
                }
              : null,
        ),
      ),
      GoRoute(
        path: AppRoutes.createRoom,
        builder: (_, state) {
          extras.add(state.extra);
          return marker('create room');
        },
      ),
      GoRoute(
        path: AppRoutes.cupTemplate,
        builder: (_, state) => marker('cup:${state.pathParameters['cupId']}'),
      ),
      GoRoute(path: AppRoutes.home, builder: (_, __) => marker('home')),
    ],
  );
  await tester.pumpWidget(
    routedApp(router, locale: locale, textScale: textScale),
  );
  await settle(tester);
  return built;
}

const _card = Key('game-over-cup-card');

FakeCupsRepository _answering(Object? result, {bool isMember = true}) =>
    FakeCupsRepository()
      ..getRoom.answer = Right(
        sampleRoomCup(result: result, isMember: isMember),
      );

void main() {
  setUpAll(loadGameFonts);

  group('the card', () {
    testWidgets('a counted game says the points and the place', (tester) async {
      await _pump(tester, repository: _answering(resultJson()));

      final card = find.byKey(_card);
      expect(card, findsOneWidget);
      expect(
        find.descendant(
          of: card,
          matching: find.text('\u2068Friday\u2069 cup'),
        ),
        findsOneWidget,
      );
      expect(find.text('You got 3 cup points'), findsOneWidget);
      expect(find.text('Now in place 2'), findsOneWidget);
      expect(find.byKey(const Key('game-over-cup-not-counted')), findsNothing);
    });

    testWidgets('points are said in the right plural', (tester) async {
      Future<void> check(int points, String text) async {
        await _pump(
          tester,
          repository: _answering(resultJson(points: points, place: 1)),
        );
        expect(find.text(text), findsOneWidget, reason: text);
      }

      await check(0, 'No cup points this time');
      await check(1, 'You got 1 cup point');
      await check(2, 'You got 2 cup points');
    });

    testWidgets('a game that did not count says so and why', (tester) async {
      await _pump(tester, repository: _answering(resultJson(counted: false)));

      expect(
        find.byKey(const Key('game-over-cup-not-counted')),
        findsOneWidget,
      );
      expect(find.text('This game did not count for the cup'), findsOneWidget);
      expect(
        find.text(
          'It may not count when fewer than 3 rounds were scored with at least '
          '3 votes each, when fewer than 3 cup members who joined before the '
          'game played at least 3 of those rounds, or when the cup had '
          'already ended. Tap to see how it works.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('game-over-cup-points')), findsNothing);
    });

    testWidgets('tapping it opens the cup', (tester) async {
      await _pump(tester, repository: _answering(resultJson()));
      await tester.tap(find.byKey(_card));
      await settle(tester);
      expect(find.text('cup:cup-1'), findsOneWidget);
    });

    testWidgets('the same in Arabic', (tester) async {
      await _pump(
        tester,
        repository: _answering(resultJson()),
        locale: const Locale('ar'),
      );
      expect(find.text('كاس \u2068Friday\u2069'), findsOneWidget);
      expect(find.text('خدت 3 نقط للكاس'), findsOneWidget);
      expect(find.text('دلوقتي في المركز 2'), findsOneWidget);
    });
  });

  group('no card', () {
    testWidgets('when the room has no cup', (tester) async {
      final repository = FakeCupsRepository()
        ..getRoom.answer = Right(noRoomCup());
      await _pump(tester, repository: repository);
      expect(find.byKey(_card), findsNothing);
      // Asked once: nothing to wait for.
      expect(repository.getRoom.calls, 1);
    });

    testWidgets('when I am not in the cup', (tester) async {
      await _pump(
        tester,
        repository: _answering(resultJson(), isMember: false),
      );
      expect(find.byKey(_card), findsNothing);
    });

    testWidgets('when the call fails, silently', (tester) async {
      final repository = FakeCupsRepository()
        ..getRoom.answer = failed(AppErrorCode.network);
      await _pump(tester, repository: repository);

      expect(find.byKey(_card), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('game-over-home')), findsOneWidget);
    });

    testWidgets('when the call says the cup is gone, silently', (tester) async {
      final repository = FakeCupsRepository()
        ..getRoom.answer = failed(AppErrorCode.cupNotFound);
      await _pump(tester, repository: repository);
      expect(find.byKey(_card), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('never in Shared-Device Mode, even when a factory is set', (
      tester,
    ) async {
      final repository = _answering(resultJson());
      final built = await _pump(
        tester,
        repository: repository,
        gameMode: GameConstants.gameModeLocal,
      );

      expect(built.factoryCalls, 0);
      expect(repository.log, isEmpty);
      expect(find.byKey(_card), findsNothing);
    });

    testWidgets('without a factory', (tester) async {
      final repository = _answering(resultJson());
      await _pump(tester, repository: repository, withFactory: false);
      expect(repository.log, isEmpty);
      expect(find.byKey(_card), findsNothing);
    });

    testWidgets('a factory that throws leaves the screen as it was', (
      tester,
    ) async {
      await _pump(
        tester,
        repository: _answering(resultJson()),
        throwingFactory: true,
      );
      expect(tester.takeException(), isNull);
      expect(find.byKey(_card), findsNothing);
      expect(find.byKey(const Key('game-over-home')), findsOneWidget);
    });
  });

  group('the room is marked finished a moment later', () {
    testWidgets('null, then the result: the card shows up', (tester) async {
      final repository = FakeCupsRepository()
        ..getRoom.answer = Right(sampleRoomCup());
      await _pump(tester, repository: repository);
      expect(find.byKey(_card), findsNothing);
      expect(repository.getRoom.calls, 1);

      repository.getRoom.answer = Right(sampleRoomCup(result: resultJson()));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();

      expect(find.byKey(_card), findsOneWidget);
      expect(repository.getRoom.calls, 2);
      // And no more asking.
      await tester.pump(const Duration(seconds: 30));
      expect(repository.getRoom.calls, 2);
    });

    testWidgets('asks after 1, then 2, then 4 seconds, then gives up', (
      tester,
    ) async {
      final repository = FakeCupsRepository()
        ..getRoom.answer = Right(sampleRoomCup());
      await _pump(tester, repository: repository);
      expect(repository.getRoom.calls, 1);

      // _pump has let 400 ms go by already.
      await tester.pump(const Duration(milliseconds: 599));
      expect(repository.getRoom.calls, 1);
      await tester.pump(const Duration(milliseconds: 1));
      expect(repository.getRoom.calls, 2);
      await tester.pump(const Duration(seconds: 2));
      expect(repository.getRoom.calls, 3);
      await tester.pump(const Duration(seconds: 4));
      expect(repository.getRoom.calls, 4);

      await tester.pump(const Duration(seconds: 60));
      expect(repository.getRoom.calls, 4);
      expect(find.byKey(_card), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('leaving the screen cancels the waiting', (tester) async {
      final repository = FakeCupsRepository()
        ..getRoom.answer = Right(sampleRoomCup());
      final built = await _pump(tester, repository: repository);
      final cubit = built.cubits.single;

      // The screen goes away while the cubit waits for its first retry.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(cubit.isClosed, isTrue);

      await tester.pump(const Duration(seconds: 60));
      expect(repository.getRoom.calls, 1);
      // A timer left behind would fail the test.
    });

    testWidgets('a call still running when the screen closes is dropped', (
      tester,
    ) async {
      final repository = FakeCupsRepository();
      final built = await _pump(tester, repository: repository);

      built.router.go(AppRoutes.home);
      await settle(tester);
      repository.getRoom.pending.single.complete(
        Right(sampleRoomCup(result: resultJson())),
      );
      await tester.pump(const Duration(seconds: 60));

      expect(tester.takeException(), isNull);
      expect(repository.getRoom.calls, 1);
    });
  });

  group('buttons', () {
    testWidgets('the card appearing late moves no button', (tester) async {
      final repository = FakeCupsRepository();
      await _pump(tester, repository: repository, size: const Size(400, 900));
      final again = tester.getTopLeft(
        find.byKey(const Key('game-over-play-again')),
      );
      final home = tester.getTopLeft(find.byKey(const Key('game-over-home')));

      repository.getRoom.pending.single.complete(
        Right(sampleRoomCup(result: resultJson())),
      );
      await settle(tester);

      expect(find.byKey(_card), findsOneWidget);
      expect(
        tester.getTopLeft(find.byKey(const Key('game-over-play-again'))),
        again,
      );
      expect(tester.getTopLeft(find.byKey(const Key('game-over-home'))), home);
    });

    testWidgets('Home works before anything has been answered', (tester) async {
      await _pump(tester, repository: FakeCupsRepository());
      await tester.tap(find.byKey(const Key('game-over-home')));
      await settle(tester);
      expect(find.text('home'), findsOneWidget);
    });
  });

  group('Play again', () {
    testWidgets('keeps the cup of this room', (tester) async {
      final built = await _pump(tester, repository: _answering(resultJson()));
      await tester.tap(find.byKey(const Key('game-over-play-again')));
      await settle(tester);

      expect(find.text('create room'), findsOneWidget);
      final seed = built.extras.single as RematchSeed;
      expect(seed.cupId, 'cup-1');
      expect(seed.previousRoomId, 'room');
    });

    testWidgets('also keeps it while the result is not there yet', (
      tester,
    ) async {
      final built = await _pump(tester, repository: _answering(null));
      await tester.tap(find.byKey(const Key('game-over-play-again')));
      await settle(tester);
      expect((built.extras.single as RematchSeed).cupId, 'cup-1');
    });

    testWidgets('survives a failed cup call: no cup, still goes on', (
      tester,
    ) async {
      final repository = FakeCupsRepository()
        ..getRoom.answer = failed(AppErrorCode.network);
      final built = await _pump(tester, repository: repository);
      await tester.tap(find.byKey(const Key('game-over-play-again')));
      await settle(tester);

      expect(find.text('create room'), findsOneWidget);
      expect((built.extras.single as RematchSeed).cupId, isNull);
    });

    testWidgets('survives a call that never answered', (tester) async {
      final built = await _pump(tester, repository: FakeCupsRepository());
      await tester.tap(find.byKey(const Key('game-over-play-again')));
      await settle(tester);

      expect(find.text('create room'), findsOneWidget);
      expect((built.extras.single as RematchSeed).cupId, isNull);
    });

    testWidgets('a room without a cup has no cup to keep', (tester) async {
      final repository = FakeCupsRepository()
        ..getRoom.answer = Right(noRoomCup());
      final built = await _pump(tester, repository: repository);
      await tester.tap(find.byKey(const Key('game-over-play-again')));
      await settle(tester);
      expect((built.extras.single as RematchSeed).cupId, isNull);
    });

    testWidgets('only the host has the button', (tester) async {
      await _pump(tester, repository: _answering(resultJson()), userId: 'u2');
      expect(find.byKey(const Key('game-over-play-again')), findsNothing);
      // The guest still sees what the game did for the cup.
      expect(find.byKey(_card), findsOneWidget);
    });
  });

  group('no overflow', () {
    final longName = 'N' * 24;
    for (final locale in [const Locale('en'), const Locale('ar')]) {
      for (final counted in [true, false]) {
        testWidgets('320 px, text scale 1.3, ${locale.languageCode}, '
            '${counted ? 'counted' : 'not counted'}', (tester) async {
          final repository = FakeCupsRepository()
            ..getRoom.answer = Right(
              roomCupFor(
                'cup-1',
                longName,
                result: counted ? resultJson() : resultJson(counted: false),
              ),
            );
          await _pump(
            tester,
            repository: repository,
            locale: locale,
            textScale: 1.3,
            size: const Size(320, 1400),
            players: [
              _player('p1', 'u1', longName, host: true),
              _player('p2', 'u2', longName),
            ],
          );

          expect(find.byKey(_card), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
