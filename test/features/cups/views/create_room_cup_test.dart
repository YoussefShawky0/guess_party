import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/room_query_service.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/room/domain/entities/rematch_seed.dart';
import 'package:guess_party/features/room/domain/entities/room.dart';
import 'package:guess_party/features/room/domain/repositories/room_repository.dart';
import 'package:guess_party/features/room/presentation/cubit/room_cubit.dart';
import 'package:guess_party/features/room/presentation/views/create_room_view.dart';

import '../../room/presentation/views/create_room_test_support.dart'
    show fakeRosterCheck;
import '../cups_view_harness.dart';

class _Query implements RoomQueryService {
  @override
  Future<String?> getRoomStatus(String roomId) async => 'finished';

  @override
  Future<List<RoomCategory>> getActiveCategories() async => const [
    RoomCategory(key: 'movies', name: 'Movies'),
  ];
}

class _Repository implements RoomRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Answers "Play again" with a new room at once.
class _Cubit extends RoomCubit {
  _Cubit(this.gameMode) : super(repository: _Repository());

  final String gameMode;

  @override
  Future<void> startGameSession(String roomId) async {}

  @override
  Future<void> createRematch({
    required RematchSeed seed,
    required String category,
    required int maxRounds,
    required int maxPlayers,
    required int roundDuration,
    required String username,
    List<String>? localPlayerNames,
    List<String?>? localPlayerAvatarIds,
  }) async {
    emit(
      RoomWithPlayerCreated(
        room: Room(
          id: 'new-room',
          hostId: 'u1',
          category: category,
          maxRounds: maxRounds,
          currentRound: 0,
          roomCode: '654321',
          status: 'waiting',
          usedCharacterIds: const [],
          maxPlayers: maxPlayers,
          roundDuration: roundDuration,
          gameMode: gameMode,
        ),
        player: const Player(
          id: 'p1',
          roomId: 'new-room',
          userId: 'u1',
          username: 'Sam',
          score: 0,
          isHost: true,
        ),
      ),
    );
  }
}

Future<List<Object?>> _playAgain(
  WidgetTester tester, {
  required String? cupId,
  String gameMode = 'online',
}) async {
  useSize(tester, const Size(800, 3000));
  final extras = <Object?>[];
  final cubit = _Cubit(gameMode);
  addTearDown(cubit.close);
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, __) => BlocProvider<RoomCubit>.value(
          value: cubit,
          child: CreateRoomView(
            username: 'Sam',
            roomQueryService: _Query(),
            checkRoster: fakeRosterCheck,
            rematch: RematchSeed(
              previousRoomId: 'old',
              gameMode: gameMode,
              category: 'movies',
              maxRounds: 3,
              maxPlayers: 4,
              roundDuration: 60,
              localNames: gameMode == 'local'
                  ? const ['Amy', 'Bob', 'Cat', 'Dan']
                  : const [],
              localAvatarIds: gameMode == 'local'
                  ? const [null, null, null, null]
                  : const [],
              cupId: cupId,
            ),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.roomWaitingTemplate,
        builder: (_, state) {
          extras.add(state.extra);
          return marker('waiting');
        },
      ),
      GoRoute(
        path: AppRoutes.roomCountdownTemplate,
        builder: (_, __) => marker('countdown'),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(routedApp(router));
  await tester.pumpAndSettle();
  if (gameMode == 'local') {
    // Step 1 only leads on to the names; Start game creates the room.
    await tester.tap(find.byKey(const Key('setup-primary-button')));
    await tester.pumpAndSettle();
  }
  await tester.tap(find.byKey(const Key('setup-primary-button')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  return extras;
}

void main() {
  testWidgets('the new room is sent to the waiting room with the cup', (
    tester,
  ) async {
    final extras = await _playAgain(tester, cupId: 'cup-1');

    expect(find.text('waiting'), findsOneWidget);
    expect(extras, ['cup-1']);
  });

  testWidgets('a rematch without a cup carries none', (tester) async {
    final extras = await _playAgain(tester, cupId: null);

    expect(find.text('waiting'), findsOneWidget);
    expect(extras, [null]);
  });

  testWidgets('a Shared-Device rematch never goes to the waiting room', (
    tester,
  ) async {
    final extras = await _playAgain(tester, cupId: null, gameMode: 'local');

    expect(find.text('countdown'), findsOneWidget);
    expect(extras, isEmpty);
  });
}
