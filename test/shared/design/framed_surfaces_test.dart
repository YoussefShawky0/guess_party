import 'package:dartz/dartz.dart' show Right;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/chat/domain/entities/chat_message.dart';
import 'package:guess_party/features/chat/presentation/cubit/chat_state.dart';
import 'package:guess_party/features/chat/presentation/widgets/chat_message_list.dart';
import 'package:guess_party/features/chat/presentation/widgets/chat_player_row.dart';
import 'package:guess_party/features/friends/domain/entities/friend_person.dart';
import 'package:guess_party/features/friends/presentation/views/widgets/friend_person_avatar.dart';
import 'package:guess_party/features/game/presentation/round/suspect_grid.dart';
import 'package:guess_party/features/game/presentation/round/talk_table/seat_layout.dart';
import 'package:guess_party/features/game/presentation/round/talk_table/table_scene.dart';
import 'package:guess_party/features/game/presentation/views/widgets/game_over_player.dart';
import 'package:guess_party/features/rewards/presentation/own_frame_builder.dart';
import 'package:guess_party/features/room/domain/entities/room.dart';
import 'package:guess_party/features/room/presentation/views/widgets/players_list.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:guess_party/shared/widgets/chat_message_bubble.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/game_ui_helpers.dart';
import '../../helpers/rewards_fakes.dart';

final _frameImage = find.byWidgetPredicate(
  (widget) =>
      widget is Image &&
      widget.image is AssetImage &&
      (widget.image as AssetImage).assetName.startsWith('assets/frames/'),
);

const _framed = [
  FrameId.laurel,
  FrameId.moon,
  FrameId.crown,
  FrameId.ice,
  FrameId.flowers,
];

Player _player(int i, {FrameId frame = FrameId.plain, String? name}) => Player(
  id: 'p$i',
  roomId: 'r',
  userId: 'u$i',
  username: name ?? 'Player $i',
  score: 0,
  isHost: i == 0,
  avatarId: 'a0${1 + i % 9}',
  frameId: frame,
);

void _phone(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}

List<Rect> _frames(WidgetTester tester) => [
  for (final element in _frameImage.evaluate())
    tester.getRect(find.byWidget(element.widget)),
];

/// No two frames touch. With [round] only the circles the pictures draw are
/// compared, not their square boxes: the corners of a box are empty, and the
/// seats of a table sit closer than the boxes are wide.
void _expectApart(List<Rect> rects, {bool round = false}) {
  expect(rects, isNotEmpty);
  for (var i = 0; i < rects.length; i++) {
    for (var j = i + 1; j < rects.length; j++) {
      final touches = round
          ? (rects[i].center - rects[j].center).distance <
                (rects[i].width + rects[j].width) / 2 - .5
          : rects[i].deflate(.01).overlaps(rects[j]);
      expect(touches, isFalse, reason: '$i ${rects[i]} touches $j ${rects[j]}');
    }
  }
}

void main() {
  setUpAll(loadGameFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('the smallest framed face', () {
    test('is 28: below it a frame takes no room', () {
      expect(PlayerAvatar.minFramedFace, 28);
      expect(PlayerAvatar.roomFor(27.9, FrameId.laurel), 0);
      expect(PlayerAvatar.roomFor(29, FrameId.laurel), greaterThan(0));
      expect(PlayerAvatar.roomFor(64, FrameId.plain), 0);
      expect(PlayerAvatar.faceIn(40, FrameId.laurel), 40);
      expect(PlayerAvatar.faceIn(64, FrameId.plain), 64);
      expect(PlayerAvatar.faceIn(100, FrameId.laurel), moreOrLessEquals(60));
    });

    testWidgets('a face of 27 is drawn without its frame', (tester) async {
      await tester.pumpWidget(
        gameTestApp(
          home: const Scaffold(
            body: Center(
              child: PlayerAvatar(
                name: 'Sam',
                size: 27,
                frameId: FrameId.laurel,
              ),
            ),
          ),
        ),
      );
      expect(_frameImage, findsNothing);
    });

    testWidgets('the 29 px face of the tab bar still gets one', (tester) async {
      await tester.pumpWidget(
        gameTestApp(
          home: const Scaffold(
            body: Center(
              child: PlayerAvatar(
                name: 'Sam',
                size: 29,
                frameId: FrameId.laurel,
              ),
            ),
          ),
        ),
      );
      expect(
        tester.getSize(_frameImage).width,
        moreOrLessEquals(29 * 640 / 384),
      );
    });

    testWidgets('with fitFrame the box stays and the face shrinks inside', (
      tester,
    ) async {
      await tester.pumpWidget(
        gameTestApp(
          home: const Scaffold(
            body: Center(
              child: PlayerAvatar(
                name: 'Sam',
                size: 90,
                avatarId: 'a07',
                frameId: FrameId.laurel,
                fitFrame: true,
              ),
            ),
          ),
        ),
      );
      expect(tester.getSize(find.byType(PlayerAvatar)), const Size(90, 90));
      expect(tester.getSize(_frameImage).width, moreOrLessEquals(90));
      expect(tester.getSize(find.byType(ClipOval)).width, moreOrLessEquals(54));
    });

    testWidgets('with fitFrame a face too small to frame keeps the box', (
      tester,
    ) async {
      await tester.pumpWidget(
        gameTestApp(
          home: const Scaffold(
            body: Center(
              child: PlayerAvatar(
                name: 'Sam',
                size: 40,
                avatarId: 'a07',
                frameId: FrameId.laurel,
                fitFrame: true,
              ),
            ),
          ),
        ),
      );
      expect(_frameImage, findsNothing);
      expect(tester.getSize(find.byType(ClipOval)).width, 40);
    });
  });

  group('Shared-Device seats', () {
    test('only the account owner keeps a frame', () {
      final seats = [
        for (var i = 0; i < 4; i++) _player(i, frame: FrameId.laurel),
      ];
      expect(
        [for (final seat in sharedDeviceSeats(seats, 'u2')) seat.frameId],
        [FrameId.plain, FrameId.plain, FrameId.laurel, FrameId.plain],
      );
      // Nothing else about a seat changes.
      expect(
        sharedDeviceSeats(seats, 'u2')[1],
        _player(1),
        reason: 'only the frame is removed',
      );
    });

    test('without an account owner nobody is framed', () {
      final seats = [for (var i = 0; i < 3; i++) _player(i, frame: _framed[i])];
      expect(
        sharedDeviceSeats(seats, null).map((seat) => seat.frameId),
        everyElement(FrameId.plain),
      );
    });
  });

  group('eight framed players in the waiting room', () {
    const room = Room(
      id: 'r',
      hostId: 'u0',
      category: '',
      maxRounds: 3,
      currentRound: 0,
      roomCode: 'ABCD',
      status: 'waiting',
      usedCharacterIds: [],
      maxPlayers: 8,
      roundDuration: 60,
      gameMode: 'online',
    );

    Future<Size> pumpList(
      WidgetTester tester,
      Size size,
      List<Player> players,
    ) async {
      _phone(tester, size);
      await tester.pumpWidget(
        gameTestApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(18),
              child: SingleChildScrollView(
                child: PlayersList(room: room, players: players),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      return tester.getSize(find.byType(PlayersList));
    }

    for (final size in const [Size(320, 568), Size(390, 844), Size(430, 932)]) {
      testWidgets('${size.width.toInt()} wide: frames apart, row unchanged', (
        tester,
      ) async {
        final plain = await pumpList(tester, size, [
          for (var i = 0; i < 8; i++) _player(i),
        ]);
        final framed = await pumpList(tester, size, [
          for (var i = 0; i < 8; i++) _player(i, frame: _framed[i % 5]),
        ]);

        expect(framed, plain, reason: 'the frames take no room of their own');
        final frames = _frames(tester);
        expect(frames, hasLength(8));
        _expectApart(frames);
        // Every frame stays inside the seat of its player.
        for (final frame in frames) {
          expect(frame.left, greaterThanOrEqualTo(0));
          expect(frame.right, lessThanOrEqualTo(size.width));
        }
        // And off the names under the faces.
        final names = find.textContaining('Player');
        for (final frame in frames) {
          for (var n = 0; n < names.evaluate().length; n++) {
            expect(frame.overlaps(tester.getRect(names.at(n))), isFalse);
          }
        }
      });
    }
  });

  group('the talk table', () {
    for (final count in [5, 8]) {
      testWidgets('$count framed seats at 320: inside the scene, apart', (
        tester,
      ) async {
        _phone(tester, const Size(360, 700));
        final layout = seatLayout(
          count: count,
          width: 320,
          cardHeight: 30,
          direction: TextDirection.ltr,
        );
        final players = [
          for (var i = 0; i < count; i++) _player(i, frame: _framed[i % 5]),
        ];
        await tester.pumpWidget(
          gameTestApp(
            home: Scaffold(
              body: Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  key: const Key('scene'),
                  width: 320,
                  height: layout.height,
                  child: TableScene(
                    players: players,
                    layout: layout,
                    lamp: const SizedBox(width: 20, height: 20),
                  ),
                ),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);

        final scene = tester.getRect(find.byKey(const Key('scene')));
        final frames = _frames(tester);
        // The faces that are big enough get a frame (the minimum is 28 px).
        final expected = [
          for (final (i, player) in players.indexed)
            if (PlayerAvatar.framedIn(
              layout.seats[i].faceRadius * 2,
              player.frameId,
            ))
              i,
        ];
        expect(frames, hasLength(expected.length));
        for (final frame in frames) {
          expect(scene.contains(frame.topLeft), isTrue, reason: '$frame');
          expect(
            scene.contains(frame.bottomRight - const Offset(.1, .1)),
            isTrue,
            reason: '$frame',
          );
        }
        if (frames.length > 1) _expectApart(frames, round: true);
        if (count == 5) expect(frames, isNotEmpty);
      });
    }
  });

  group('game over', () {
    Widget avatar(Player player, double size) => GameOverAvatar(
      entry: (player: player, place: 2, score: 10),
      size: size,
    );

    testWidgets('a framed face keeps the size of the plain one', (
      tester,
    ) async {
      for (final size in [64.0, 88.0]) {
        await tester.pumpWidget(
          gameTestApp(
            home: Scaffold(body: Center(child: avatar(_player(1), size))),
          ),
        );
        final plain = tester.getSize(find.byType(GameOverAvatar));
        await tester.pumpWidget(
          gameTestApp(
            home: Scaffold(
              body: Center(
                child: avatar(_player(1, frame: FrameId.moon), size),
              ),
            ),
          ),
        );
        expect(tester.getSize(find.byType(GameOverAvatar)), plain);
        expect(tester.getSize(_frameImage).width, moreOrLessEquals(size));
      }
    });

    testWidgets('a row face too small for a frame keeps its medal ring', (
      tester,
    ) async {
      await tester.pumpWidget(
        gameTestApp(
          home: Scaffold(
            body: Center(child: avatar(_player(1, frame: FrameId.moon), 40)),
          ),
        ),
      );
      expect(_frameImage, findsNothing);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).border != null,
        ),
        findsOneWidget,
      );
    });
  });

  group('voting', () {
    testWidgets('the suspect cards show the frame inside the same card', (
      tester,
    ) async {
      _phone(tester, const Size(390, 844));
      Future<Size> pump(FrameId frame) async {
        await tester.pumpWidget(
          gameTestApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: SuspectGrid(
                  candidates: [
                    for (var i = 1; i < 5; i++) _player(i, frame: frame),
                  ],
                  selectedId: null,
                  onSelect: (_) {},
                ),
              ),
            ),
          ),
        );
        return tester.getSize(find.byType(SuspectGrid));
      }

      final plain = await pump(FrameId.plain);
      expect(await pump(FrameId.laurel), plain);
      final frames = _frames(tester);
      expect(frames, hasLength(4));
      _expectApart(frames);
    });
  });

  group('friends', () {
    testWidgets('a framed friend keeps room for the frame on every side', (
      tester,
    ) async {
      FriendPerson person(FrameId frame) => FriendPerson(
        userId: 'u1',
        displayName: 'Mona',
        avatarId: 'a07',
        frameId: frame,
      );
      await tester.pumpWidget(
        gameTestApp(
          home: Scaffold(
            body: Center(
              child: FriendPersonAvatar(
                person: person(FrameId.plain),
                size: 48,
              ),
            ),
          ),
        ),
      );
      expect(
        tester.getSize(find.byType(FriendPersonAvatar)),
        const Size(48, 48),
      );
      expect(_frameImage, findsNothing);

      await tester.pumpWidget(
        gameTestApp(
          home: Scaffold(
            body: Center(
              child: FriendPersonAvatar(person: person(FrameId.ice), size: 48),
            ),
          ),
        ),
      );
      final room = PlayerAvatar.roomFor(48, FrameId.ice);
      expect(
        tester.getSize(find.byType(FriendPersonAvatar)),
        Size(48 + 2 * room, 48 + 2 * room),
      );
      final box = tester.getRect(find.byType(FriendPersonAvatar));
      expect(box.contains(tester.getRect(_frameImage).topLeft), isTrue);
      expect(
        box.contains(
          tester.getRect(_frameImage).bottomRight - const Offset(.1, .1),
        ),
        isTrue,
      );
    });
  });

  group('chat', () {
    testWidgets('the players row keeps its height and the frames apart', (
      tester,
    ) async {
      _phone(tester, const Size(360, 700));
      Future<Size> pump(List<Player> players) async {
        await tester.pumpWidget(
          gameTestApp(
            home: Scaffold(
              body: ChatPlayerRow(
                players: players,
                selectedId: 'p2',
                waitingIds: const {},
                onSelect: (_) {},
              ),
            ),
          ),
        );
        return tester.getSize(find.byType(ChatPlayerRow));
      }

      final plain = await pump([for (var i = 1; i < 6; i++) _player(i)]);
      final framed = await pump([
        for (var i = 1; i < 6; i++) _player(i, frame: _framed[i - 1]),
      ]);
      expect(framed, plain);
      expect(_frames(tester), hasLength(5));
      _expectApart(_frames(tester));
      // The ring that says who is asked is still there.
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Container &&
              w.foregroundDecoration is BoxDecoration &&
              (w.foregroundDecoration! as BoxDecoration).border != null,
        ),
        findsNWidgets(5),
      );
    });

    testWidgets('a message shows the frame of the player who wrote it', (
      tester,
    ) async {
      final players = {'p1': _player(1, frame: FrameId.moon), 'p2': _player(2)};
      ChatMessage message(String id, String playerId) => ChatMessage(
        id: id,
        roomId: 'r',
        roundId: 'x',
        playerId: playerId,
        username: players[playerId]!.username,
        content: 'hello $id',
        createdAt: DateTime(2027),
      );
      await tester.pumpWidget(
        gameTestApp(
          home: Scaffold(
            body: ChatMessageList(
              state: ChatLoaded(
                messages: [message('m1', 'p1'), message('m2', 'p2')],
                mutedPlayerIds: const {},
              ),
              controller: ScrollController(),
              players: players,
              currentPlayerId: 'p9',
              loadOlder: () {},
              onMessageActions: (_) {},
              compact: false,
            ),
          ),
        ),
      );
      final bubbles = {
        for (final bubble in tester.widgetList<ChatMessageBubble>(
          find.byType(ChatMessageBubble),
        ))
          bubble.message.id: bubble.senderFrame,
      };
      expect(bubbles, {'m1': FrameId.moon, 'm2': FrameId.plain});
    });
  });

  group('the places of the account owner', () {
    Future<void> pumpOwn(WidgetTester tester, {Widget? provider}) async {
      await tester.pumpWidget(
        gameTestApp(
          home:
              provider ??
              OwnFrameBuilder(
                builder: (context, frame) => Text('frame:${frame.name}'),
              ),
        ),
      );
    }

    testWidgets('are plain without the rewards', (tester) async {
      await pumpOwn(tester);
      expect(find.text('frame:plain'), findsOneWidget);
    });

    testWidgets('follow the rewards, and stay plain when the server is gone', (
      tester,
    ) async {
      final repo = FakeRewardsRepository.answering(
        rewardsSnapshot(frame: FrameId.moon, moon: true),
      );
      final cubit = await loadedRewards(repo);
      await pumpOwn(
        tester,
        provider: BlocProvider.value(
          value: cubit,
          child: OwnFrameBuilder(
            builder: (context, frame) => Text('frame:${frame.name}'),
          ),
        ),
      );
      expect(find.text('frame:moon'), findsOneWidget);

      repo.save = () async => Right(rewardsSnapshot(moon: true));
      await tester.runAsync(() => cubit.selectFrame(FrameId.plain));
      await tester.pump();
      expect(find.text('frame:plain'), findsOneWidget);

      // A server that disappears keeps the last good answer, never an error.
      repo.read = FakeRewardsRepository.missing;
      await tester.runAsync(cubit.refresh);
      await tester.pump();
      expect(find.text('frame:plain'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(cubit.close);
    });
  });
}
