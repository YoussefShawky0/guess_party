import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/room/domain/entities/room.dart';
import 'package:guess_party/features/room/domain/entities/room_invite.dart';
import 'package:guess_party/features/room/domain/entities/room_session.dart';
import 'package:guess_party/features/room/domain/repositories/room_repository.dart';
import 'package:guess_party/features/room/presentation/cubit/room_cubit.dart';
import 'package:guess_party/features/room/presentation/views/waiting_room_view.dart';

import 'package:guess_party/features/room/presentation/views/widgets/start_game_button.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:guess_party/features/room/presentation/views/widgets/waiting_room_body.dart';

import '../../../../helpers/critical_layout.dart';
import '../../../../helpers/game_ui_helpers.dart';

void main() {
  setUpAll(loadGameFonts);
  for (final (:size, :scale, :locale) in criticalLayouts) {
    testWidgets(
      'waiting room with ten wide names at $size scale $scale ${locale.languageCode}',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        var starts = 0;
        await tester.pumpWidget(
          gameTestApp(
            locale: locale,
            textScale: scale,
            home: Scaffold(
              body: WaitingRoomBody(
                header: const SizedBox(height: 48),
                room: const Room(
                  id: 'room-1',
                  roomCode: 'ABC123',
                  hostId: 'u1',
                  maxRounds: 3,
                  maxPlayers: 10,
                  roundDuration: 60,
                  status: 'waiting',
                  category: 'animals',
                  currentRound: 0,
                  usedCharacterIds: [],
                  gameMode: 'online',
                ),
                players: [
                  for (var i = 0; i < 10; i++)
                    Player(
                      id: 'p$i',
                      roomId: 'room-1',
                      userId: 'u$i',
                      username: wideName,
                      score: 0,
                      isHost: i == 0,
                      isOnline: true,
                    ),
                ],
                isHost: true,
                onStartGame: () => starts++,
              ),
            ),
          ),
        );
        final start = find.byType(StartGameButton);
        await expectReachableAction(tester, start, size);
        await tester.tap(start);
        await tester.tap(start);
        expect(starts, 1);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }

  TestWidgetsFlutterBinding.ensureInitialized();

  group('frames in the waiting room', () {
    final frameImages = find.byWidgetPredicate(
      (widget) =>
          widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName.startsWith('assets/frames/'),
    );

    Future<void> open(WidgetTester tester, {required String mode}) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final cubit = TestRoomCubit();
      addTearDown(cubit.close);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: BlocProvider<RoomCubit>.value(
            value: cubit,
            child: WaitingRoomView(
              roomId: 'room-1',
              currentUserIdResolver: () => 'u1',
            ),
          ),
        ),
      );
      // The view first loads the room itself; the answer comes after that.
      await tester.pumpAndSettle();
      cubit.emitState(
        RoomDetailsLoaded(
          Room(
            id: 'room-1',
            roomCode: 'ABC123',
            hostId: 'u1',
            maxRounds: 3,
            maxPlayers: 6,
            roundDuration: 60,
            status: 'waiting',
            category: 'animals',
            currentRound: 0,
            usedCharacterIds: const [],
            gameMode: mode,
          ),
          players: [
            for (var i = 1; i <= 4; i++)
              Player(
                id: 'p$i',
                roomId: 'room-1',
                userId: 'u$i',
                username: 'Player $i',
                score: 0,
                isHost: i == 1,
                frameId: FrameId.laurel,
              ),
          ],
        ),
      );
      await tester.pump();
      await tester.pump();
    }

    testWidgets('online: every player wears the frame the server says', (
      tester,
    ) async {
      await open(tester, mode: 'online');
      expect(frameImages, findsNWidgets(4));
    });

    testWidgets('shared phone: only the account owner wears one', (
      tester,
    ) async {
      await open(tester, mode: 'local');
      expect(frameImages, findsOneWidget);
      final owner = tester.widget<PlayerAvatar>(
        find
            .ancestor(of: frameImages, matching: find.byType(PlayerAvatar))
            .first,
      );
      expect(owner.name, 'Player 1');
    });
  });
  testWidgets('navigates once to countdown when room becomes active', (
    tester,
  ) async {
    final cubit = TestRoomCubit();
    var countdownBuilds = 0;
    final router = GoRouter(
      initialLocation: '/room/room-1/waiting',
      routes: [
        GoRoute(
          path: '/room/:roomId/waiting',
          builder: (context, state) => BlocProvider<RoomCubit>.value(
            value: cubit,
            child: WaitingRoomView(
              roomId: state.pathParameters['roomId']!,
              currentUserIdResolver: () => null,
              playersListBuilder: (_) => const SizedBox.shrink(),
            ),
          ),
        ),
        GoRoute(
          path: '/room/:roomId/countdown',
          builder: (context, state) {
            countdownBuilds++;
            return const Scaffold(body: Text('Countdown'));
          },
        ),
        GoRoute(
          path: '/home',
          builder: (context, state) => const Scaffold(body: Text('Home')),
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp.router(routerConfig: router, theme: AppTheme.darkTheme),
    );

    cubit.emitState(
      RoomDetailsLoaded(roomWithStatus('active'), players: const []),
    );
    await tester.pumpAndSettle();

    cubit.emitState(
      RoomDetailsLoaded(roomWithStatus('active'), players: const []),
    );
    await tester.pumpAndSettle();

    expect(find.text('Countdown'), findsOneWidget);
    expect(countdownBuilds, 1);

    await cubit.close();
  });
}

class TestRoomCubit extends RoomCubit {
  TestRoomCubit() : this._(FakeRoomRepository());

  TestRoomCubit._(FakeRoomRepository repository)
    : super(repository: repository);

  void emitState(RoomState state) {
    emit(state);
  }
}

class FakeRoomRepository implements RoomRepository {
  @override
  ResultFuture<RoomSession> createRematch({
    required String requestId,
    required String previousRoomId,
    required String category,
    required int maxRounds,
    required int maxPlayers,
    required int roundDuration,
    required String hostUsername,
    required List<String> localNames,
    String? hostAvatarId,
    List<String?> localAvatarIds = const [],
  }) async => throw UnimplementedError();

  @override
  ResultFuture<RoomSession?> respondToRematchInvite({
    required String roomId,
    required bool accept,
  }) async => const Right(null);

  @override
  Stream<List<RoomInvite>> watchRoomInvites({required String roomId}) =>
      const Stream.empty();

  @override
  Stream<List<RoomInvite>> watchMyRematchInvites({
    required String previousRoomId,
    required String userId,
  }) => const Stream.empty();

  @override
  ResultFuture<RoomSession> createRoom({
    required String requestId,
    required String category,
    required int maxRounds,
    required int maxPlayers,
    required int roundDuration,
    required String gameMode,
    required String hostUsername,
    required List<String> localNames,
    String? hostAvatarId,
    List<String?> localAvatarIds = const [],
  }) async {
    final room = roomWithStatus('waiting');
    final currentPlayer = player(room.id);
    return Right(
      RoomSession(
        room: room,
        currentPlayer: currentPlayer,
        players: [currentPlayer],
      ),
    );
  }

  @override
  ResultFuture<RoomSession> joinRoom({
    required String roomCode,
    required String username,
  }) async {
    final room = roomWithStatus('waiting');
    final currentPlayer = player(room.id);
    return Right(
      RoomSession(
        room: room,
        currentPlayer: currentPlayer,
        players: [currentPlayer],
      ),
    );
  }

  @override
  ResultFuture<Room> getRoomDetails({required String roomId}) async {
    return Right(roomWithStatus('waiting'));
  }

  @override
  ResultFuture<List<Player>> getRoomPlayers({required String roomId}) async {
    return const Right([]);
  }

  @override
  ResultFuture<void> leaveRoom({
    required String playerId,
    required String roomId,
    required bool isHost,
  }) async {
    return const Right(null);
  }

  @override
  ResultFuture<void> markStalePlayersOffline({
    required String roomId,
    required int staleSeconds,
  }) async {
    return const Right(null);
  }

  @override
  ResultFuture<String> startGame(String roomId) async {
    return const Right('round-1');
  }

  @override
  ResultFuture<void> updatePlayerStatus({
    required String playerId,
    required bool isOnline,
  }) async {
    return const Right(null);
  }

  @override
  Stream<Room> watchRoomDetails({required String roomId}) {
    return const Stream.empty();
  }

  @override
  Stream<List<Player>> watchRoomPlayers({required String roomId}) {
    return const Stream.empty();
  }
}

Room roomWithStatus(String status) {
  return Room(
    id: 'room-1',
    hostId: 'host-1',
    category: 'movies',
    maxRounds: 5,
    currentRound: 0,
    roomCode: '123456',
    status: status,
    usedCharacterIds: const [],
    maxPlayers: 6,
    roundDuration: 60,
    gameMode: 'online',
  );
}

Player player(String roomId) {
  return Player(
    id: 'player-1',
    roomId: roomId,
    userId: 'user-1',
    username: 'Host',
    score: 0,
    isHost: true,
  );
}
