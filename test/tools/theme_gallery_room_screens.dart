import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/room/domain/entities/room.dart';
import 'package:guess_party/features/room/presentation/cubit/room_cubit.dart';
import 'package:guess_party/features/room/presentation/views/join_room_view.dart';
import 'package:guess_party/features/room/presentation/views/waiting_room_view.dart';

import '../features/room/presentation/views/create_room_test_support.dart';
import '../features/room/presentation/views/join_room_view_test.dart'
    show JoinTestSession;
import '../features/room/presentation/views/waiting_room_view_test.dart'
    show TestRoomCubit;
import 'theme_gallery_support.dart';

Future<void> _createRoom(
  WidgetTester tester,
  bool light, {
  bool allCategories = false,
  bool roster = false,
}) async {
  galleryView(tester);
  await pumpCreateRoom(
    tester,
    locale: galleryLocale,
    theme: galleryTheme(light),
    size: galleryPhone,
  );
  if (allCategories) await openAllCategories(tester);
  if (roster) {
    await goToRoster(tester);
    await typeNames(tester, ['شوقي', 'يارا', 'كريم']);
  }
}

Future<void> _joinRoom(WidgetTester tester, bool light) async {
  galleryView(tester);
  final cubit = TestRoomCubit();
  addTearDown(cubit.close);
  await tester.pumpWidget(
    galleryApp(
      light,
      BlocProvider<RoomCubit>.value(
        value: cubit,
        child: JoinRoomView(session: JoinTestSession()),
      ),
    ),
  );
  await tester.pump();
  await tester.enterText(find.byType(TextField), '4819');
  await tester.pump();
}

Future<void> _waitingRoom(WidgetTester tester, bool light) async {
  galleryView(tester);
  final cubit = TestRoomCubit();
  addTearDown(cubit.close);
  await tester.pumpWidget(
    galleryApp(
      light,
      BlocProvider<RoomCubit>.value(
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
  const faces = ['a02', 'a14', 'a28', 'a37', 'a07'];
  const names = ['شوقي', 'يارا', 'كريم', 'منى', 'هاني'];
  cubit.emitState(
    RoomDetailsLoaded(
      const Room(
        id: 'room-1',
        roomCode: '481902',
        hostId: 'u1',
        maxRounds: 3,
        maxPlayers: 6,
        roundDuration: 60,
        status: 'waiting',
        category: 'animals',
        currentRound: 0,
        usedCharacterIds: [],
        gameMode: 'online',
      ),
      players: [
        for (var i = 0; i < names.length; i++)
          Player(
            id: 'p$i',
            roomId: 'room-1',
            userId: 'u${i + 1}',
            username: names[i],
            score: 0,
            isHost: i == 0,
            isOnline: i != 3,
            avatarId: faces[i],
          ),
      ],
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void addRoomScreens() {
  galleryShot('02-create-room-1-first-step', _createRoom);
  galleryShot(
    '02-create-room-2-all-categories',
    (t, l) => _createRoom(t, l, allCategories: true),
  );
  galleryShot('03-who-plays', (t, l) => _createRoom(t, l, roster: true));
  galleryShot('04-join-room', _joinRoom);
  galleryShot('05-waiting-room', _waitingRoom);
}
