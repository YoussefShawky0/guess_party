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

const _hostClosed = 'Host has closed the room. Returning to home.';
const _roomClosed = 'The room was closed. Returning to home.';

class _Repository implements RoomRepository {
  int leaves = 0;

  @override
  ResultFuture<void> updatePlayerStatus({
    required String playerId,
    required bool isOnline,
  }) async => const Right(null);

  @override
  ResultFuture<void> leaveRoom({
    required String playerId,
    required String roomId,
    required bool isHost,
  }) async {
    leaves++;
    return const Right(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Cubit extends RoomCubit {
  _Cubit(_Repository repository) : super(repository: repository);

  void setState(RoomState state) => emit(state);
}

RoomDetailsLoaded _room(
  String gameMode,
  String status, {
  List<int> seats = const [1, 2],
}) => RoomDetailsLoaded(
  Room(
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
  ),
  players: [
    for (final n in seats)
      Player(
        id: 'row-$n',
        roomId: 'room-1',
        userId: 'u$n',
        username: 'Member $n',
        score: 0,
        isHost: n == 1,
        isOnline: true,
      ),
  ],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _Repository repository;
  late _Cubit cubit;

  /// The waiting room as [userId] sees it. Host is `u1`.
  Future<void> open(WidgetTester tester, {required String userId}) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    repository = _Repository();
    cubit = _Cubit(repository);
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
          path: AppRoutes.roomCountdownTemplate,
          builder: (context, state) => const Scaffold(body: Text('Countdown')),
        ),
        GoRoute(
          path: AppRoutes.home,
          builder: (context, state) => const Scaffold(body: Text('Home')),
        ),
      ],
    );
    addTearDown(router.dispose);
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
  }

  Future<void> show(WidgetTester tester, RoomState state) async {
    cubit.setState(state);
    await tester.pump();
    await tester.pump();
  }

  testWidgets('a host back in a finished Online room is sent home with a '
      'notice', (tester) async {
    await open(tester, userId: 'u1');
    await show(tester, _room('online', 'waiting'));
    expect(find.text(_roomClosed), findsNothing);

    await show(tester, _room('online', 'finished'));
    expect(find.text(_roomClosed), findsOneWidget);
    expect(find.text(_hostClosed), findsNothing);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('a guest still hears that the host closed the room', (
    tester,
  ) async {
    await open(tester, userId: 'u2');
    await show(tester, _room('online', 'waiting'));
    await show(tester, _room('online', 'finished'));
    expect(find.text(_hostClosed), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('the notice shows once when the room is reported twice', (
    tester,
  ) async {
    await open(tester, userId: 'u1');
    await show(tester, _room('online', 'waiting'));
    await show(tester, _room('online', 'finished'));
    // A changed roster, so the second report is not dropped as equal.
    await show(tester, _room('online', 'finished', seats: [1]));
    expect(find.text(_roomClosed), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
    // A second notice would wait in line and show after the first.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text(_roomClosed), findsNothing);
  });

  testWidgets('a host who leaves on purpose gets no notice', (tester) async {
    await open(tester, userId: 'u1');
    await show(tester, _room('online', 'waiting'));
    await tester.binding.handlePopRoute();
    await tester.pump();
    // Leaving the room finishes it: the host asked for that.
    await show(tester, _room('online', 'finished'));
    await tester.pumpAndSettle();
    expect(find.text(_roomClosed), findsNothing);
    expect(find.text(_hostClosed), findsNothing);
    expect(repository.leaves, 1);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('starting the game still goes to the countdown', (tester) async {
    await open(tester, userId: 'u1');
    await show(tester, _room('online', 'waiting'));
    await show(tester, _room('online', 'active'));
    await tester.pumpAndSettle();
    expect(find.text('Countdown'), findsOneWidget);
    expect(find.text(_roomClosed), findsNothing);
  });

  testWidgets('a Shared-Device host gets no notice, as before', (tester) async {
    await open(tester, userId: 'u1');
    await show(tester, _room('local', 'waiting'));
    await show(tester, _room('local', 'finished'));
    await tester.pump(const Duration(seconds: 3));
    expect(find.text(_roomClosed), findsNothing);
    expect(find.text(_hostClosed), findsNothing);
    expect(find.text('Home'), findsNothing);
  });
}
