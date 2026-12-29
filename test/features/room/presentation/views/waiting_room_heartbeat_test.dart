import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/game_feedback.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/room/domain/entities/room.dart';
import 'package:guess_party/features/room/domain/repositories/room_repository.dart';
import 'package:guess_party/features/room/presentation/cubit/room_cubit.dart';
import 'package:guess_party/features/room/presentation/views/waiting_room_view.dart';
import 'package:guess_party/l10n/app_localizations.dart';

/// Records every write the waiting room makes, in order.
class _Repository implements RoomRepository {
  final log = <String>[];
  Completer<void>? holdStatus;
  Completer<void>? holdLeave;
  bool failCleanup = false;

  int get statusWrites => log.where((e) => e.startsWith('status')).length;
  int get leaves => log.where((e) => e.startsWith('leave')).length;
  int get cleanups => log.where((e) => e.startsWith('cleanup')).length;

  @override
  ResultFuture<void> updatePlayerStatus({
    required String playerId,
    required bool isOnline,
  }) async {
    log.add('status:$playerId:$isOnline');
    await holdStatus?.future;
    return const Right(null);
  }

  @override
  ResultFuture<void> leaveRoom({
    required String playerId,
    required String roomId,
    required bool isHost,
  }) async {
    log.add('leave:$playerId:host=$isHost');
    await holdLeave?.future;
    return const Right(null);
  }

  @override
  ResultFuture<void> markStalePlayersOffline({
    required String roomId,
    required int staleSeconds,
  }) async {
    log.add('cleanup:$roomId:$staleSeconds');
    if (failCleanup) throw StateError('offline');
    return const Right(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Cubit extends RoomCubit {
  _Cubit(_Repository repository) : super(repository: repository);

  void setState(RoomState state) => emit(state);
}

Room _room(String gameMode, {String status = 'waiting'}) => Room(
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

RoomDetailsLoaded _roster({
  String gameMode = 'online',
  int hostN = 1,
  List<int> members = const [1, 2],
}) => RoomDetailsLoaded(
  _room(gameMode),
  players: [
    for (final n in members)
      Player(
        id: 'row-$n',
        roomId: 'room-1',
        userId: 'u$n',
        username: 'Member $n',
        score: 0,
        isHost: n == hostN,
        isOnline: true,
      ),
  ],
);

const _tick = Duration(seconds: 25);

class _Room {
  _Room(this.tester, this.repository, this.cubit);

  final WidgetTester tester;
  final _Repository repository;
  final _Cubit cubit;

  Future<void> show(RoomState state) async {
    cubit.setState(state);
    await tester.pump();
    await tester.pump();
  }

  Future<void> lifecycle(List<AppLifecycleState> states) async {
    for (final state in states) {
      tester.binding.handleAppLifecycleStateChanged(state);
      await tester.pump();
    }
  }

  Future<void> goToBackground() => lifecycle([
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]);

  Future<void> comeBack() => lifecycle([
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]);

  Future<void> systemBack() async {
    await tester.binding.handlePopRoute();
    await tester.pump();
  }

  Future<void> headerBack() async {
    await tester.tap(find.byKey(const Key('page-header-back')));
    await tester.pump();
  }

  Future<void> wait(Duration duration) => tester.pump(duration);

  Future<void> close() => tester.pumpWidget(const SizedBox.shrink());
}

Future<_Room> _open(WidgetTester tester, {String? userId = 'u2'}) async {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  addTearDown(
    () => tester.binding.handleAppLifecycleStateChanged(
      AppLifecycleState.resumed,
    ),
  );
  final repository = _Repository();
  final cubit = _Cubit(repository);
  addTearDown(cubit.close);
  final router = GoRouter(
    initialLocation: '/room/room-1/waiting',
    routes: [
      GoRoute(
        path: '/room/:roomId/waiting',
        builder: (context, state) => BlocProvider<RoomCubit>.value(
          value: cubit,
          child: WaitingRoomView(
            roomId: 'room-1',
            currentUserIdResolver: () => userId,
            playersListBuilder: (_) => const SizedBox.shrink(),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const Scaffold(body: Text('Home')),
      ),
    ],
  );
  await tester.pumpWidget(
    RepositoryProvider<GameFeedback>.value(
      value: SilentGameFeedback(),
      child: MaterialApp.router(
        routerConfig: router,
        theme: AppTheme.darkTheme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  return _Room(tester, repository, cubit);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('heartbeat', () {
    testWidgets('one write when the player is known, then one every 25 s', (
      tester,
    ) async {
      final room = await _open(tester);
      await room.show(_roster());
      expect(room.repository.log, ['status:row-2:true']);

      await room.wait(_tick);
      expect(room.repository.statusWrites, 2);
      await room.wait(_tick);
      expect(room.repository.statusWrites, 3);
      expect(room.repository.log, isNot(contains('status:row-2:false')));
      await room.close();
    });

    testWidgets('a roster update or a host change sends nothing extra', (
      tester,
    ) async {
      final room = await _open(tester);
      await room.show(_roster());
      await room.show(_roster(members: [1, 2, 3]));
      await room.show(_roster(hostN: 2));
      expect(room.repository.statusWrites, 1);
      await room.close();
    });

    testWidgets('inactive changes nothing', (tester) async {
      final room = await _open(tester);
      await room.show(_roster());
      await room.lifecycle([AppLifecycleState.inactive]);
      expect(room.repository.statusWrites, 1);
      await room.wait(_tick);
      expect(room.repository.statusWrites, 2);
      await room.close();
    });

    testWidgets('the background reports nothing and stops the ticks', (
      tester,
    ) async {
      final room = await _open(tester);
      await room.show(_roster());
      await room.goToBackground();
      await room.wait(const Duration(minutes: 2));
      expect(room.repository.log, ['status:row-2:true']);
      await room.close();
    });

    testWidgets('resume sends one write and keeps exactly one timer', (
      tester,
    ) async {
      final room = await _open(tester);
      await room.show(_roster());
      await room.goToBackground();
      await room.comeBack();
      expect(room.repository.statusWrites, 2);

      await room.wait(_tick);
      expect(room.repository.statusWrites, 3);
      await room.wait(_tick);
      expect(room.repository.statusWrites, 4);
      await room.close();
    });

    testWidgets('an id that arrives in the background waits for resume', (
      tester,
    ) async {
      final room = await _open(tester);
      await room.goToBackground();
      await room.show(_roster());
      await room.wait(const Duration(minutes: 2));
      expect(room.repository.log, isEmpty);

      await room.comeBack();
      expect(room.repository.log, ['status:row-2:true']);
      await room.wait(_tick);
      expect(room.repository.statusWrites, 2);
      await room.close();
    });

    testWidgets('the id is kept while the roster briefly lacks the player', (
      tester,
    ) async {
      final room = await _open(tester);
      await room.show(_roster());
      await room.show(_roster(members: [1]));
      await room.wait(_tick);
      expect(room.repository.statusWrites, 2);

      await room.systemBack();
      expect(room.repository.log.last, 'leave:row-2:host=false');
      await room.close();
    });

    testWidgets('Shared-Device sends no heartbeat at all', (tester) async {
      final room = await _open(tester);
      await room.show(_roster(gameMode: 'local'));
      await room.wait(const Duration(minutes: 2));
      await room.goToBackground();
      await room.comeBack();
      await room.wait(const Duration(minutes: 2));
      expect(room.repository.log, isEmpty);
      await room.close();
    });
  });

  // A host who left to share the code must keep the room for minutes, so the
  // window is 300 s and a client asks at most once a minute.
  group('stale cleanup', () {
    const minute = Duration(minutes: 1);

    testWidgets('one request a minute with a 300 s window', (tester) async {
      final room = await _open(tester);
      await room.show(_roster());
      await room.wait(const Duration(seconds: 59));
      expect(room.repository.cleanups, 0);

      await room.wait(const Duration(seconds: 1));
      expect(room.repository.log, contains('cleanup:room-1:300'));
      expect(room.repository.cleanups, 1);

      await room.wait(minute);
      expect(room.repository.cleanups, 2);
      await room.close();
    });

    testWidgets('nothing while the app is in the background', (tester) async {
      final room = await _open(tester);
      await room.show(_roster());
      await room.goToBackground();
      await room.wait(const Duration(minutes: 5));
      expect(room.repository.cleanups, 0);
      await room.close();
    });

    testWidgets('back in the foreground it waits a full minute again', (
      tester,
    ) async {
      final room = await _open(tester);
      await room.show(_roster());
      await room.wait(const Duration(seconds: 50));
      await room.goToBackground();
      await room.comeBack();
      await room.wait(const Duration(seconds: 59));
      expect(room.repository.cleanups, 0);

      await room.wait(const Duration(seconds: 1));
      expect(room.repository.cleanups, 1);
      await room.close();
    });

    testWidgets('Shared-Device asks for nothing', (tester) async {
      final room = await _open(tester);
      await room.show(_roster(gameMode: 'local'));
      await room.wait(const Duration(minutes: 3));
      expect(room.repository.cleanups, 0);
      await room.close();
    });

    testWidgets('nothing before the player shows up in the roster', (
      tester,
    ) async {
      final room = await _open(tester);
      await room.wait(const Duration(minutes: 3));
      expect(room.repository.cleanups, 0);
      await room.close();
    });

    testWidgets('a failed request does not stop the next one', (tester) async {
      final room = await _open(tester);
      room.repository.failCleanup = true;
      await room.show(_roster());
      await room.wait(minute);
      await room.wait(minute);
      expect(room.repository.cleanups, 2);
      await room.close();
    });

    testWidgets('nothing once the player has chosen to leave', (tester) async {
      final room = await _open(tester);
      await room.show(_roster());
      room.repository.holdLeave = Completer<void>();
      await room.systemBack();
      await room.wait(const Duration(minutes: 3));
      expect(room.repository.cleanups, 0);

      room.repository.holdLeave!.complete();
      await tester.pumpAndSettle();
    });
  });

  group('leaving', () {
    testWidgets('system back leaves once and nothing is written after', (
      tester,
    ) async {
      final room = await _open(tester);
      await room.show(_roster());
      room.repository.holdLeave = Completer<void>();

      await room.systemBack();
      expect(room.repository.log, [
        'status:row-2:true',
        'leave:row-2:host=false',
      ]);

      // The leave is still pending: nothing may bring the player back.
      await room.wait(const Duration(minutes: 2));
      await room.goToBackground();
      await room.comeBack();
      await room.show(_roster(members: [1, 2, 3]));
      expect(room.repository.log, [
        'status:row-2:true',
        'leave:row-2:host=false',
      ]);

      room.repository.holdLeave!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);
      expect(room.repository.leaves, 1);
    });

    testWidgets('the header button uses the same path', (tester) async {
      final room = await _open(tester);
      await room.show(_roster());
      room.repository.holdLeave = Completer<void>();

      await room.headerBack();
      await room.wait(const Duration(minutes: 2));
      expect(room.repository.log, [
        'status:row-2:true',
        'leave:row-2:host=false',
      ]);

      room.repository.holdLeave!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);
      expect(room.repository.leaves, 1);
    });

    testWidgets('a double press leaves once', (tester) async {
      final room = await _open(tester);
      await room.show(_roster());
      room.repository.holdLeave = Completer<void>();

      await room.systemBack();
      await room.headerBack();
      await room.systemBack();
      room.repository.holdLeave!.complete();
      await tester.pumpAndSettle();

      expect(room.repository.leaves, 1);
      expect(find.text('Home'), findsOneWidget);
    });

    testWidgets('a heartbeat in flight finishes before the leave', (
      tester,
    ) async {
      final room = await _open(tester);
      room.repository.holdStatus = Completer<void>();
      await room.show(_roster());
      expect(room.repository.log, ['status:row-2:true']);

      await room.systemBack();
      expect(room.repository.leaves, 0);

      room.repository.holdStatus!.complete();
      await tester.pumpAndSettle();
      expect(room.repository.log, [
        'status:row-2:true',
        'leave:row-2:host=false',
      ]);
      expect(find.text('Home'), findsOneWidget);
    });

    testWidgets('a heartbeat that never answers is waited for about 2 s', (
      tester,
    ) async {
      final room = await _open(tester);
      room.repository.holdStatus = Completer<void>();
      await room.show(_roster());

      await room.systemBack();
      await room.wait(const Duration(milliseconds: 1900));
      expect(room.repository.leaves, 0);

      await room.wait(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(room.repository.leaves, 1);
      expect(find.text('Home'), findsOneWidget);

      // It lands after all, so the player is taken out again.
      room.repository.holdStatus!.complete();
      await tester.pumpAndSettle();
      expect(room.repository.leaves, 2);
    });

    testWidgets('a game that starts during the leave does not pull back', (
      tester,
    ) async {
      final room = await _open(tester);
      await room.show(_roster());
      room.repository.holdLeave = Completer<void>();
      await room.systemBack();

      final roster = _roster();
      await room.show(
        RoomDetailsLoaded(
          _room('online', status: 'active'),
          players: roster.players,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsNothing);
      expect(find.byType(WaitingRoomView), findsOneWidget);

      room.repository.holdLeave!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);
    });

    testWidgets('the host flag follows the roster', (tester) async {
      final room = await _open(tester);
      await room.show(_roster());
      await room.show(_roster(hostN: 2));

      await room.systemBack();
      await tester.pumpAndSettle();
      expect(room.repository.log.last, 'leave:row-2:host=true');
    });

    testWidgets('an unknown player just goes home', (tester) async {
      final room = await _open(tester, userId: null);
      await room.show(_roster());

      await room.systemBack();
      await tester.pumpAndSettle();
      expect(room.repository.log, isEmpty);
      expect(find.text('Home'), findsOneWidget);
    });

    testWidgets('Shared-Device leaves like the header always did', (
      tester,
    ) async {
      final room = await _open(tester, userId: 'u1');
      await room.show(_roster(gameMode: 'local'));

      await room.headerBack();
      await tester.pumpAndSettle();
      expect(room.repository.log, ['leave:row-1:host=true']);
      expect(find.text('Home'), findsOneWidget);
    });
  });
}
