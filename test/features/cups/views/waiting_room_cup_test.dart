import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/cups/presentation/cubit/room_cup_cubit.dart';
import 'package:guess_party/features/room/domain/entities/room.dart';
import 'package:guess_party/features/room/domain/repositories/room_repository.dart';
import 'package:guess_party/features/room/presentation/cubit/room_cubit.dart';
import 'package:guess_party/features/room/presentation/views/waiting_room_view.dart';
import 'package:guess_party/features/room/presentation/views/widgets/share_room_button.dart';
import 'package:guess_party/features/room/presentation/views/widgets/start_game_button.dart';

import '../../../helpers/game_ui_helpers.dart';
import '../../../helpers/recording_analytics.dart';
import '../cups_test_data.dart';
import '../cups_view_harness.dart';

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
}

Room _room({String gameMode = 'online', String status = 'waiting'}) => Room(
  id: 'room-1',
  hostId: 'u1',
  category: 'movies',
  maxRounds: 3,
  currentRound: 0,
  roomCode: '123456',
  status: status,
  usedCharacterIds: const [],
  maxPlayers: 6,
  roundDuration: 60,
  gameMode: gameMode,
);

Player _member(int n, {bool online = true}) => Player(
  id: 'row-$n',
  roomId: 'room-1',
  userId: 'u$n',
  username: 'Member $n',
  score: 0,
  isHost: n == 1,
  isOnline: online,
);

RoomDetailsLoaded _loaded({
  String gameMode = 'online',
  String status = 'waiting',
  List<Player>? players,
}) => RoomDetailsLoaded(
  _room(gameMode: gameMode, status: status),
  players: players ?? [_member(1), _member(2)],
);

class _Harness {
  _Harness(this.room, this.repository);

  final _TestRoomCubit room;
  final FakeCupsRepository repository;
  final cubits = <RoomCupCubit>[];
  final analytics = RecordingAnalytics();
  int built = 0;
}

/// A repository for a host with two running cups, in a room without a cup.
FakeCupsRepository _hostRepository() => FakeCupsRepository()
  ..getRoom.answer = Right(noRoomCup())
  ..myCups.answer = Right(
    sampleMyCups(
      running: [
        cupSummaryJson(),
        cupSummaryJson(
          overrides: {
            'id': 'cup-2',
            'name': 'Saturday',
            'ends_in_seconds': 7200,
          },
        ),
      ],
    ),
  );

Future<_Harness> _pump(
  WidgetTester tester, {
  FakeCupsRepository? repository,
  String userId = 'u1',
  String gameMode = 'online',
  List<Player>? players,
  bool withFactory = true,
  bool throwingFactory = false,
  String? initialCupId,
  Locale locale = const Locale('en'),
  double textScale = 1,
  Size size = const Size(800, 1600),
  bool showRoom = true,
  bool withInvite = false,
}) async {
  useSize(tester, size);
  final roomCubit = _TestRoomCubit();
  addTearDown(roomCubit.close);
  final harness = _Harness(roomCubit, repository ?? _hostRepository());

  await tester.pumpWidget(
    gameTestApp(
      locale: locale,
      textScale: textScale,
      home: BlocProvider<RoomCubit>.value(
        value: roomCubit,
        child: WaitingRoomView(
          roomId: 'room-1',
          currentUserIdResolver: () => userId,
          playersListBuilder: (_) => const SizedBox.shrink(),
          initialCupId: initialCupId,
          // Only opened by a tap; here it just shows the button.
          createInviteFriendsCubit: withInvite
              ? () => throw StateError('not opened')
              : null,
          createRoomCupCubit: withFactory
              ? () {
                  harness.built++;
                  if (throwingFactory) throw StateError('boom');
                  final cubit = RoomCupCubit(
                    repository: harness.repository,
                    roomId: 'room-1',
                    analytics: harness.analytics,
                  );
                  harness.cubits.add(cubit);
                  return cubit;
                }
              : null,
        ),
      ),
    ),
  );
  if (showRoom) {
    roomCubit.setRoom(_loaded(gameMode: gameMode, players: players));
    await settle(tester);
  }
  return harness;
}

const _button = Key('waiting-room-cup-button');
const _section = Key('waiting-room-cup');

Future<void> _openPicker(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(_button));
  await tester.pump();
  await tester.tap(find.byKey(_button));
  await settle(tester);
}

void main() {
  setUpAll(loadGameFonts);

  for (final (size, scale) in const [
    (Size(360, 640), 1.0),
    (Size(320, 640), 1.3),
  ]) {
    for (final locale in const [Locale('en'), Locale('ar')]) {
      testWidgets('a host on a small phone reaches the cup and Start: '
          '$size x$scale $locale', (tester) async {
        await _pump(
          tester,
          repository: _hostRepository()
            ..getRoom.answer = Right(
              roomCupFor('cup-1', 'Friday', membersInRoom: 2),
            ),
          size: size,
          textScale: scale,
          locale: locale,
          withInvite: true,
        );
        expect(tester.takeException(), isNull);
        expect(
          tester.getBottomLeft(find.byType(StartGameButton)).dy,
          lessThanOrEqualTo(size.height),
        );
        expect(
          find.byKey(const Key('waiting-room-invite-friends')).hitTestable(),
          findsOneWidget,
        );
        await _openPicker(tester);
        expect(find.byKey(const Key('cup-picker-none')), findsOneWidget);
      });
    }
  }

  group('the host', () {
    testWidgets('sees "Play for a cup" when there are running cups', (
      tester,
    ) async {
      final harness = await _pump(tester);

      expect(find.byKey(_button), findsOneWidget);
      expect(find.text('Play for a cup'), findsOneWidget);
      expect(harness.built, 1);
      expect(harness.repository.log, ['getRoom:room-1', 'myCups']);
    });

    testWidgets('sees nothing without running cups, and can still start', (
      tester,
    ) async {
      final repository = _hostRepository()
        ..myCups.answer = Right(sampleMyCups(running: []));
      await _pump(tester, repository: repository);

      expect(find.byKey(_section), findsNothing);
      expect(find.text('Play for a cup'), findsNothing);
      expect(find.byType(StartGameButton), findsOneWidget);
    });

    testWidgets('sees nothing when both calls fail', (tester) async {
      final repository = FakeCupsRepository()
        ..getRoom.answer = failed(AppErrorCode.network)
        ..myCups.answer = failed(AppErrorCode.network);
      await _pump(tester, repository: repository);

      expect(find.byKey(_section), findsNothing);
      expect(tester.takeException(), isNull);
      expect(find.byType(StartGameButton), findsOneWidget);
    });

    testWidgets('sees nothing when only the room call fails', (tester) async {
      final repository = _hostRepository()
        ..getRoom.answer = failed(AppErrorCode.network);
      await _pump(tester, repository: repository);

      // Running cups are known, so the button is there; nothing is chosen.
      expect(find.text('Play for a cup'), findsOneWidget);
    });

    testWidgets('sees the chosen cup and can still change it', (tester) async {
      final repository = _hostRepository()
        ..getRoom.answer = Right(sampleRoomCup())
        ..myCups.answer = failed(AppErrorCode.network);
      await _pump(tester, repository: repository);

      // No list of choices, but a cup is set: the row stays.
      expect(find.text('\u2068Friday\u2069'), findsOneWidget);
    });

    testWidgets('only the first state starts the calls', (tester) async {
      final harness = await _pump(tester);
      // The same players again (someone went offline, nobody came or left).
      harness.room.setRoom(
        _loaded(players: [_member(1), _member(2, online: false)]),
      );
      await settle(tester);
      harness.room.setRoom(_loaded(players: [_member(2), _member(1)]));
      await settle(tester);

      expect(harness.built, 1);
      expect(
        harness.repository.log.where((l) => l.startsWith('getRoom')),
        hasLength(1),
      );
      expect(harness.repository.myCups.calls, 1);
    });
  });

  group('everyone else', () {
    testWidgets('sees which cup it is, and no button', (tester) async {
      final repository = FakeCupsRepository()
        ..getRoom.answer = Right(sampleRoomCup());
      final harness = await _pump(tester, repository: repository, userId: 'u2');

      expect(find.byKey(const Key('waiting-room-cup-name')), findsOneWidget);
      expect(find.text('\u2068Friday\u2069'), findsOneWidget);
      expect(find.byKey(_button), findsNothing);
      // A guest never asks for the host's cups.
      expect(harness.repository.log, ['getRoom:room-1']);
    });

    testWidgets('sees nothing when the room has no cup', (tester) async {
      final repository = FakeCupsRepository()
        ..getRoom.answer = Right(noRoomCup());
      await _pump(tester, repository: repository, userId: 'u2');
      expect(find.byKey(_section), findsNothing);
    });

    testWidgets('sees nothing when the call fails', (tester) async {
      final repository = FakeCupsRepository()
        ..getRoom.answer = failed(AppErrorCode.cupNotFound);
      await _pump(tester, repository: repository, userId: 'u2');
      expect(find.byKey(_section), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('learns of a cup when the players change', (tester) async {
      final repository = FakeCupsRepository()
        ..getRoom.answer = Right(noRoomCup());
      final harness = await _pump(tester, repository: repository, userId: 'u2');
      expect(find.byKey(_section), findsNothing);

      repository.getRoom.answer = Right(sampleRoomCup(membersInRoom: 3));
      harness.room.setRoom(
        _loaded(players: [_member(1), _member(2), _member(3)]),
      );
      await settle(tester);

      expect(find.byKey(_section), findsOneWidget);
      expect(
        harness.repository.log.where((l) => l.startsWith('getRoom')),
        hasLength(2),
      );
    });

    testWidgets('a leaving player is a change too', (tester) async {
      final repository = FakeCupsRepository()
        ..getRoom.answer = Right(sampleRoomCup(membersInRoom: 3));
      final harness = await _pump(
        tester,
        repository: repository,
        userId: 'u2',
        players: [_member(1), _member(2), _member(3)],
      );
      repository.getRoom.answer = Right(sampleRoomCup(membersInRoom: 2));
      harness.room.setRoom(_loaded());
      await settle(tester);

      expect(
        find.byKey(const Key('waiting-room-cup-need-members')),
        findsOneWidget,
      );
    });
  });

  group('hints', () {
    testWidgets('fewer than 3 cup members in the room says so', (tester) async {
      final repository = _hostRepository()
        ..getRoom.answer = Right(sampleRoomCup(membersInRoom: 2));
      await _pump(tester, repository: repository);

      expect(
        find.text(
          'At least 3 cup members must be in the room for the game to count.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('3 or more says nothing', (tester) async {
      final repository = _hostRepository()
        ..getRoom.answer = Right(sampleRoomCup(membersInRoom: 3));
      await _pump(tester, repository: repository);
      expect(
        find.byKey(const Key('waiting-room-cup-need-members')),
        findsNothing,
      );
    });

    testWidgets('no cup, no hint', (tester) async {
      await _pump(tester);
      expect(
        find.byKey(const Key('waiting-room-cup-need-members')),
        findsNothing,
      );
    });

    testWidgets('a guest who is not in the cup is told', (tester) async {
      final repository = FakeCupsRepository()
        ..getRoom.answer = Right(sampleRoomCup(isMember: false));
      await _pump(tester, repository: repository, userId: 'u2');

      expect(
        find.byKey(const Key('waiting-room-cup-not-member')),
        findsOneWidget,
      );
    });

    testWidgets('a member is not told', (tester) async {
      final repository = FakeCupsRepository()
        ..getRoom.answer = Right(sampleRoomCup());
      await _pump(tester, repository: repository, userId: 'u2');
      expect(
        find.byKey(const Key('waiting-room-cup-not-member')),
        findsNothing,
      );
    });
  });

  group('the picker', () {
    testWidgets('lists the running cups and "No cup"', (tester) async {
      final harness = await _pump(tester);
      await _openPicker(tester);

      expect(
        find.text(
          'Pick one of your running cups. You can change it until the game starts.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('cup-picker-none')), findsOneWidget);
      expect(find.byKey(const Key('cup-picker-cup-1')), findsOneWidget);
      expect(find.byKey(const Key('cup-picker-cup-2')), findsOneWidget);
      expect(find.text('Saturday'), findsOneWidget);
      expect(find.text('2 hours left'), findsOneWidget);
      // "No cup" is the chosen one.
      expect(
        find.descendant(
          of: find.byKey(const Key('cup-picker-none')),
          matching: find.byIcon(Icons.check_circle),
        ),
        findsOneWidget,
      );
      // Opening it refreshes the list.
      expect(harness.repository.myCups.calls, 2);
    });

    testWidgets('choosing saves it, closes the sheet and shows it', (
      tester,
    ) async {
      final harness = await _pump(tester);
      harness.repository.setRoom.answer = Right(
        roomCupFor('cup-2', 'Saturday'),
      );
      await _openPicker(tester);
      await tester.tap(find.byKey(const Key('cup-picker-cup-2')));
      await settle(tester);

      expect(harness.repository.log, contains('setRoom:room-1:cup-2'));
      expect(find.byKey(const Key('cup-picker-none')), findsNothing);
      expect(find.text('\u2068Saturday\u2069'), findsOneWidget);
      expect(harness.analytics.names, ['cup_room_chosen']);
    });

    testWidgets('the chosen cup is marked when it opens again', (tester) async {
      final harness = await _pump(tester);
      harness.repository.setRoom.answer = Right(sampleRoomCup());
      await _openPicker(tester);
      await tester.tap(find.byKey(const Key('cup-picker-cup-1')));
      await settle(tester);
      await _openPicker(tester);

      expect(
        find.descendant(
          of: find.byKey(const Key('cup-picker-cup-1')),
          matching: find.byIcon(Icons.check_circle),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('cup-picker-none')),
          matching: find.byIcon(Icons.check_circle),
        ),
        findsNothing,
      );
    });

    testWidgets('"No cup" clears it', (tester) async {
      final repository = _hostRepository()
        ..getRoom.answer = Right(sampleRoomCup());
      final harness = await _pump(tester, repository: repository);
      harness.repository.setRoom.answer = Right(noRoomCup());
      await _openPicker(tester);
      await tester.tap(find.byKey(const Key('cup-picker-none')));
      await settle(tester);

      expect(harness.repository.log, contains('setRoom:room-1:null'));
      expect(find.text('Play for a cup'), findsOneWidget);
      expect(harness.analytics.events, isEmpty);
    });

    testWidgets('a failure stays in the sheet and keeps the old choice', (
      tester,
    ) async {
      final harness = await _pump(tester);
      harness.repository.setRoom.answer = failed(AppErrorCode.cupRoomLocked);
      await _openPicker(tester);
      await tester.tap(find.byKey(const Key('cup-picker-cup-2')));
      await settle(tester);

      expect(find.byKey(const Key('cup-picker-action-error')), findsOneWidget);
      expect(
        find.text(
          'Only the host can choose the cup, and only while the room is waiting.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('cup-picker-cup-2')), findsOneWidget);
      expect(harness.analytics.events, isEmpty);
    });

    testWidgets('two quick taps save once', (tester) async {
      final harness = await _pump(tester);
      await _openPicker(tester);
      await tester.tap(find.byKey(const Key('cup-picker-cup-2')));
      await tester.pump();
      await tester.tap(
        find.byKey(const Key('cup-picker-cup-1')),
        warnIfMissed: false,
      );
      await tester.pump();

      expect(
        harness.repository.log.where((l) => l.startsWith('setRoom')),
        hasLength(1),
      );
      harness.repository.setRoom.pending.single.complete(
        Right(sampleRoomCup()),
      );
      await settle(tester);
    });

    testWidgets('a failed list has a retry', (tester) async {
      final repository = _hostRepository()
        ..getRoom.answer = Right(sampleRoomCup())
        ..myCups.answer = failed(AppErrorCode.network);
      await _pump(tester, repository: repository);
      await _openPicker(tester);

      expect(find.byKey(const Key('cup-picker-error')), findsOneWidget);
      repository.myCups.answer = Right(sampleMyCups());
      await tester.tap(find.byKey(const Key('cup-picker-retry')));
      await settle(tester);

      expect(find.byKey(const Key('cup-picker-cup-1')), findsOneWidget);
    });
  });

  group('the room does not wait for any of this', () {
    testWidgets('the cup row appearing late moves no button', (tester) async {
      final repository = FakeCupsRepository();
      final harness = await _pump(tester, repository: repository);
      Offset at(Finder f) => tester.getTopLeft(f);
      final start = at(find.byType(StartGameButton));
      final share = at(find.byType(ShareRoomButton));
      expect(find.byKey(_section), findsNothing);

      repository.getRoom.pending.single.complete(Right(sampleRoomCup()));
      repository.myCups.pending.single.complete(Right(sampleMyCups()));
      await settle(tester);

      expect(find.byKey(_section), findsOneWidget);
      expect(at(find.byType(StartGameButton)), start);
      expect(at(find.byType(ShareRoomButton)), share);
      expect(harness.built, 1);
    });

    testWidgets('the room starting while the picker is open', (tester) async {
      useSize(tester, const Size(800, 1600));
      final roomCubit = _TestRoomCubit();
      addTearDown(roomCubit.close);
      final repository = _hostRepository();
      final cubits = <RoomCupCubit>[];
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, __) => BlocProvider<RoomCubit>.value(
              value: roomCubit,
              child: WaitingRoomView(
                roomId: 'room-1',
                currentUserIdResolver: () => 'u1',
                playersListBuilder: (_) => const SizedBox.shrink(),
                createRoomCupCubit: () {
                  final cubit = RoomCupCubit(
                    repository: repository,
                    roomId: 'room-1',
                  );
                  cubits.add(cubit);
                  return cubit;
                },
              ),
            ),
          ),
          GoRoute(
            path: '/room/:roomId/countdown',
            builder: (_, __) => marker('countdown'),
          ),
        ],
      );
      await tester.pumpWidget(routedApp(router));
      roomCubit.setRoom(_loaded());
      await settle(tester);

      await _openPicker(tester);
      await tester.tap(find.byKey(const Key('cup-picker-cup-2')));
      await tester.pump();
      // The room starts while the choice is still being saved.
      roomCubit.setRoom(_loaded(status: 'active'));
      await settle(tester);

      expect(find.text('countdown'), findsOneWidget);
      expect(find.byKey(const Key('cup-picker-none')), findsNothing);

      // The save ends after everything is gone: nothing happens.
      repository.setRoom.pending.single.complete(
        failed(AppErrorCode.cupRoomLocked),
      );
      await settle(tester);

      expect(tester.takeException(), isNull);
      expect(cubits.single.isClosed, isTrue);
    });

    testWidgets('the row is gone once the room is no longer waiting', (
      tester,
    ) async {
      useSize(tester, const Size(800, 1600));
      final roomCubit = _TestRoomCubit();
      addTearDown(roomCubit.close);
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, __) => BlocProvider<RoomCubit>.value(
              value: roomCubit,
              child: WaitingRoomView(
                roomId: 'room-1',
                currentUserIdResolver: () => 'u1',
                playersListBuilder: (_) => const SizedBox.shrink(),
                createRoomCupCubit: () => RoomCupCubit(
                  repository: _hostRepository(),
                  roomId: 'room-1',
                ),
              ),
            ),
          ),
          GoRoute(path: '/home', builder: (_, __) => marker('home')),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(routedApp(router));
      roomCubit.setRoom(_loaded());
      await settle(tester);
      expect(find.byKey(_section), findsOneWidget);

      // Not a start, just a room that closed: the page goes home a bit later.
      roomCubit.setRoom(_loaded(status: 'finished'));
      await settle(tester);
      expect(find.byKey(_section), findsNothing);

      await tester.pump(const Duration(seconds: 2));
      await settle(tester);
      expect(find.text('home'), findsOneWidget);
    });

    testWidgets('a call that never ends changes nothing', (tester) async {
      final repository = FakeCupsRepository();
      await _pump(tester, repository: repository);

      expect(find.byKey(_section), findsNothing);
      expect(find.byType(StartGameButton), findsOneWidget);
      expect(
        tester.widget<StartGameButton>(find.byType(StartGameButton)).isEnabled,
        isTrue,
      );
    });

    testWidgets('a Shared-Device room never asks for a cup', (tester) async {
      final harness = await _pump(tester, gameMode: 'local');

      expect(harness.built, 0);
      expect(harness.repository.log, isEmpty);
      expect(find.byKey(_section), findsNothing);
    });

    testWidgets('without a factory there is no cup row', (tester) async {
      final harness = await _pump(tester, withFactory: false);
      expect(harness.repository.log, isEmpty);
      expect(find.byKey(_section), findsNothing);
    });

    testWidgets('a factory that throws leaves the room as it was', (
      tester,
    ) async {
      final harness = await _pump(tester, throwingFactory: true);

      expect(harness.built, 1);
      expect(find.byKey(_section), findsNothing);
      expect(tester.takeException(), isNull);
      expect(find.byType(StartGameButton), findsOneWidget);
    });

    testWidgets('the cubit is closed with the screen', (tester) async {
      final harness = await _pump(tester);
      final cubit = harness.cubits.single;
      expect(cubit.isClosed, isFalse);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();

      expect(cubit.isClosed, isTrue);
    });

    testWidgets('a screen opened with the room already known reads the cup', (
      tester,
    ) async {
      useSize(tester, const Size(800, 1600));
      final roomCubit = _TestRoomCubit()..setRoom(_loaded());
      addTearDown(roomCubit.close);
      final repository = _hostRepository();
      await tester.pumpWidget(
        gameTestApp(
          home: BlocProvider<RoomCubit>.value(
            value: roomCubit,
            child: WaitingRoomView(
              roomId: 'room-1',
              currentUserIdResolver: () => 'u1',
              playersListBuilder: (_) => const SizedBox.shrink(),
              createRoomCupCubit: () =>
                  RoomCupCubit(repository: repository, roomId: 'room-1'),
            ),
          ),
        ),
      );
      await settle(tester);
      await settle(tester);

      expect(repository.log, ['getRoom:room-1', 'myCups']);
      expect(find.byKey(_button), findsOneWidget);
    });
  });

  group('"Play again" keeps the cup', () {
    testWidgets('the host sets it once, before reading', (tester) async {
      final repository = _hostRepository()
        ..setRoom.answer = Right(sampleRoomCup());
      final harness = await _pump(
        tester,
        repository: repository,
        initialCupId: 'cup-1',
      );

      expect(harness.repository.log, ['setRoom:room-1:cup-1', 'myCups']);
      expect(find.text('\u2068Friday\u2069'), findsOneWidget);

      // More players later: only a read, never a second set.
      harness.room.setRoom(
        _loaded(players: [_member(1), _member(2), _member(3)]),
      );
      await settle(tester);
      expect(
        harness.repository.log.where((l) => l.startsWith('setRoom')),
        hasLength(1),
      );
    });

    testWidgets('a failure is skipped silently and the room is read', (
      tester,
    ) async {
      final repository = _hostRepository()
        ..setRoom.answer = failed(AppErrorCode.cupNotFound);
      final harness = await _pump(
        tester,
        repository: repository,
        initialCupId: 'cup-1',
      );

      expect(harness.repository.log, [
        'setRoom:room-1:cup-1',
        'myCups',
        'getRoom:room-1',
      ]);
      expect(find.text('Play for a cup'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a guest never sets it', (tester) async {
      final repository = FakeCupsRepository()
        ..getRoom.answer = Right(noRoomCup());
      final harness = await _pump(
        tester,
        repository: repository,
        userId: 'u2',
        initialCupId: 'cup-1',
      );
      expect(harness.repository.log, ['getRoom:room-1']);
    });
  });

  group('no overflow', () {
    final longName = 'N' * 24;
    // The room screen itself leaves little room for the players on a small
    // phone with large text; the cup section is capped to half of it and
    // scrolls, so it can neither overflow nor push anything off screen.
    const small = Size(320, 700);
    const ordinary = Size(360, 800);

    FakeCupsRepository longCup() => _hostRepository()
      ..getRoom.answer = Right(
        roomCupFor('cup-1', longName, membersInRoom: 2, isMember: false),
      );

    for (final locale in [const Locale('en'), const Locale('ar')]) {
      for (final userId in ['u1', 'u2']) {
        final who = userId == 'u1' ? 'host' : 'guest';

        testWidgets(
          '320 x 700 px, text scale 1.3, ${locale.languageCode}, $who',
          (tester) async {
            await _pump(
              tester,
              repository: longCup(),
              userId: userId,
              locale: locale,
              textScale: 1.3,
              size: small,
            );

            expect(tester.takeException(), isNull);
            expect(find.byKey(_section), findsOneWidget);
            if (userId == 'u1') {
              final start = find.byType(StartGameButton);
              expect(start, findsOneWidget);
              expect(tester.getBottomLeft(start).dy, lessThanOrEqualTo(700));
            }
          },
        );

        testWidgets(
          '360 x 800 px, text scale 1.3, ${locale.languageCode}, $who, '
          'with the picker',
          (tester) async {
            await _pump(
              tester,
              repository: longCup(),
              userId: userId,
              locale: locale,
              textScale: 1.3,
              size: ordinary,
            );

            expect(tester.takeException(), isNull);
            expect(find.byKey(_section), findsOneWidget);
            if (userId == 'u1') {
              await _openPicker(tester);
              expect(tester.takeException(), isNull);
              expect(find.byKey(const Key('cup-picker-none')), findsOneWidget);
            }
          },
        );
      }
    }

    testWidgets('the cup section never moves Start or Share', (tester) async {
      final without = await _pump(
        tester,
        withFactory: false,
        textScale: 1.3,
        size: small,
      );
      expect(without.built, 0);
      final start = tester.getTopLeft(find.byType(StartGameButton));
      final share = tester.getTopLeft(find.byType(ShareRoomButton));

      await _pump(tester, repository: longCup(), textScale: 1.3, size: small);
      expect(find.byKey(_section), findsOneWidget);
      expect(tester.getTopLeft(find.byType(StartGameButton)), start);
      expect(tester.getTopLeft(find.byType(ShareRoomButton)), share);
      expect(tester.takeException(), isNull);
    });
  });
}
