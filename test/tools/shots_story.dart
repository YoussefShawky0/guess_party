import 'dart:io';
import 'dart:ui' as ui;

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/entities/character.dart';
import 'package:guess_party/features/game/domain/entities/local_role_reveal_data.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/domain/repositories/game_repository.dart';
import 'package:guess_party/features/game/presentation/cubit/game_cubit.dart';
import 'package:guess_party/features/game/presentation/cubit/local_role_reveal_cubit.dart';
import 'package:guess_party/features/game/presentation/views/game_over_view.dart';
import 'package:guess_party/features/game/presentation/views/local_role_reveal_view.dart';
import 'package:guess_party/features/game/presentation/views/widgets/local_role_reveal/role_reveal_action_button.dart';
import 'package:guess_party/features/game/presentation/views/widgets/online_game_content.dart';
import 'package:guess_party/features/room/domain/entities/room.dart';
import 'package:guess_party/features/room/presentation/cubit/room_cubit.dart';
import 'package:guess_party/features/room/presentation/views/waiting_room_view.dart';

import '../features/room/presentation/views/waiting_room_view_test.dart'
    show TestRoomCubit;
import '../helpers/game_test_fixtures.dart';
import '../helpers/online_round_helpers.dart';
import 'theme_gallery_support.dart';

/// The one round of friends that the store pictures and the iPhone pictures
/// both draw: five friends play "The Pyramids" (places); Karim is the imposter
/// and the group catches him.

/// `ar` or `en`; the test sets it in `setUpAll`, like [galleryLocale].
String shotsLang = 'ar';

/// Light theme, unless the script asks for the dark one.
bool shotsLight = true;

/// Where the PNGs go, `<root>/<lang>/<name>.png`, and their size in pixels.
String shotsRoot = 'build/store-shots';
Size shotsPixels = const Size(1170, 2532);

const shotFaces = ['a02', 'a14', 'a28', 'a37', 'a07'];
const _names = {
  'ar': ['شوقي', 'يارا', 'كريم', 'منى', 'هاني'],
  'en': ['Sam', 'Yara', 'Karim', 'Mona', 'Hany'],
};

List<String> get shotNames => _names[shotsLang]!;

/// `places`, with its own drawing (it is in `wordPictureIds`).
const pyramids = Character(
  id: '57686c9d-8e30-4a75-8455-36ca0434337c',
  name: 'الأهرامات',
  nameEn: 'The Pyramids',
  emoji: '🛕',
  category: 'places',
  difficulty: 'easy',
  isActive: true,
);

/// Karim, p2, is the imposter; p0 (the host) is whose phone it is.
const shotImposter = 'p2';

const _chat = {
  'ar': [
    'مكان قديم أوي',
    'زمان كنا بنروحه رحلة مدرسة',
    'الجو هناك حر',
    'بتتصور جنبه',
  ],
  'en': [
    'Very, very old',
    'We went on a school trip',
    'It gets hot there',
    'Everyone takes a photo',
  ],
};

List<Player> shotFriends([Map<String, int> scores = const {}]) => [
  for (var i = 0; i < 5; i++)
    Player(
      id: 'p$i',
      roomId: 'room-1',
      userId: 'u$i',
      username: shotNames[i],
      score: scores['p$i'] ?? 0,
      isHost: i == 0,
      avatarId: shotFaces[i],
    ),
];

/// After round 2 of 3: Karim (p2) is caught, all four others found him.
const afterRoundTwo = {'p0': 20, 'p1': 20, 'p2': 0, 'p3': 30, 'p4': 10};

/// After round 3: Sam (p0) escaped as the imposter.
const finalScores = {'p0': 40, 'p1': 20, 'p2': 0, 'p3': 30, 'p4': 10};

RoundInfo shotRound(GamePhase phase, {Map<String, String?> votes = const {}}) =>
    onlineRound(
      roundNumber: 2,
      phase: phase,
      character: pyramids,
      imposterId: shotImposter,
      required: 5,
      votes: votes,
    ).copyWith(
      phaseEndTime: phase2Clock.after(const Duration(seconds: 47)),
      imposterRevealed: phase == GamePhase.results,
    );

class ShotRevealRepository implements GameRepository {
  @override
  Future<Either<Failure, LocalRoleRevealData>> getLocalRoleRevealData({
    required String roomId,
  }) async => Right(
    LocalRoleRevealData(
      roundId: 'round-1',
      imposterPlayerId: shotImposter,
      character: pyramids,
      players: shotFriends(),
    ),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

/// An online game as Sam (p0) sees it.
GameLoaded shotState(RoundInfo round, Map<String, int> scores) => onlineLoaded(
  round: round,
  playerCount: 5,
  players: shotFriends(scores),
  scores: scores,
  totalRounds: 3,
);

/// Phone view at the gallery's pixel ratio, with the insets of a phone.
void shotView(WidgetTester tester) => galleryView(tester, scale: 3);

/// Decodes every picture on screen, so the capture does not catch one half
/// loaded.
Future<void> decodeShownImages(WidgetTester tester) async {
  for (var pass = 0; pass < 2; pass++) {
    final images = find.byType(Image).evaluate().toList();
    await tester.runAsync(
      () => Future.wait([
        for (final image in images)
          precacheImage((image.widget as Image).image, image),
      ]),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// The text a screen shows, for the language check of the iPhone shots.
List<String> shownTexts(WidgetTester tester) => [
  for (final text in tester.widgetList<RichText>(find.byType(RichText)))
    text.text.toPlainText(),
  for (final field in tester.widgetList<EditableText>(
    find.byType(EditableText),
  ))
    field.controller.text,
];

/// Lets the entry animations finish, decodes the pictures, writes the PNG.
Future<void> shot(
  WidgetTester tester,
  String name, {
  Duration wait = const Duration(milliseconds: 1500),
  void Function(List<String> texts)? onTexts,
}) async {
  await tester.pump(wait);
  await decodeShownImages(tester);
  await tester.pump(const Duration(milliseconds: 100));
  expect(tester.takeException(), isNull);
  onTexts?.call(shownTexts(tester));
  final image = await galleryCapture(tester);
  expect(image.width, shotsPixels.width.round());
  expect(image.height, shotsPixels.height.round());
  await tester.runAsync(() async {
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$shotsRoot/$shotsLang/$name.png');
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(bytes!.buffer.asUint8List());
    image.dispose();
  });
  await tester.pumpWidget(const SizedBox.shrink());
}

/// The state of the Shared-Device role cards: [index] is who holds the phone.
enum RoleCardStage {
  /// "Pass the phone to ..."
  pass,

  /// The card is turned over, still covered.
  hidden,

  /// The card is scratched clean.
  open,
}

Future<void> roleCard(
  WidgetTester tester, {
  required int index,
  required RoleCardStage stage,
}) async {
  shotView(tester);
  final cubit = LocalRoleRevealCubit(repository: ShotRevealRepository());
  addTearDown(cubit.close);
  await tester.pumpWidget(
    galleryApp(
      shotsLight,
      BlocProvider.value(
        value: cubit,
        child: const LocalRoleRevealScreen(roomId: 'room-1'),
      ),
    ),
  );
  await cubit.load('room-1');
  await tester.pumpAndSettle();
  final action = find.byType(RoleRevealActionButton);
  for (var i = 0; i <= index; i++) {
    if (i == index && stage == RoleCardStage.pass) break;
    await tester.tap(action);
    await tester.pumpAndSettle();
    if (i == index && stage == RoleCardStage.hidden) break;
    await _scratch(tester);
    if (i < index) {
      await tester.tap(action);
      await tester.pumpAndSettle();
    }
  }
}

/// Scratches the cover, row by row, like a finger would. The brush counts the
/// points it passes, so the finger moves in small steps (one jump per row
/// would clear the picture but never reach the "scratched enough" mark).
Future<void> _scratch(WidgetTester tester) async {
  final cover = tester.getRect(find.byKey(const Key('scratch-cover')));
  final finger = await tester.startGesture(
    Offset(cover.left + 4, cover.top + 8),
  );
  for (var y = cover.top + 8; y < cover.bottom; y += 20) {
    await finger.moveTo(Offset(cover.left + 4, y));
    for (var x = cover.left + 4; x < cover.right; x += 16) {
      await finger.moveTo(Offset(x, y));
    }
  }
  await finger.up();
  await tester.pumpAndSettle();
}

Future<void> onlineRoundScreen(
  WidgetTester tester,
  RoundInfo round,
  Map<String, int> scores, {
  FakeChatRepository? chat,
  String? tapKey,
}) async {
  shotView(tester);
  final state = shotState(round, scores);
  final repository = chat ?? FakeChatRepository();
  addTearDown(repository.incoming.close);
  await tester.pumpWidget(
    onlineRoundApp(
      cubit: FakeGameCubit(state),
      chat: repository,
      locale: galleryLocale,
      brightness: shotsLight ? Brightness.light : Brightness.dark,
      child: OnlineGameContent(
        state: state,
        currentPlayer: state.gameState.players.first,
        isFinalizingVoting: false,
        onPhaseTimeUp: () {},
        onSkipHints: () {},
        onSkipVoting: () {},
        onShowResults: () {},
        onNextRound: () {},
        onGameEnd: () {},
        onVote: (_) {},
        onLeave: () {},
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1500));
  if (tapKey != null) {
    await tester.tap(find.byKey(Key(tapKey)));
    await tester.pump(const Duration(milliseconds: 400));
  }
}

/// Hints: Yara, Mona, Karim (the vague one), Hany; Sam owns the phone.
Future<void> hintsScreen(WidgetTester tester) {
  final lines = _chat[shotsLang]!;
  const speakers = [1, 3, 2, 4];
  final chat = FakeChatRepository(
    messages: [
      for (var i = 0; i < lines.length; i++)
        chatMessageFrom(
          'm$i',
          'p${speakers[i]}',
          shotNames[speakers[i]],
          lines[i],
          createdAt: phase2Clock.now.subtract(Duration(seconds: 40 - i * 10)),
        ),
    ],
  );
  return onlineRoundScreen(tester, shotRound(GamePhase.hints), const {
    'p0': 20,
    'p1': 10,
    'p2': 0,
    'p3': 20,
    'p4': 0,
  }, chat: chat);
}

/// Voting: Yara and Mona have voted, Sam has Karim chosen.
Future<void> voteScreen(WidgetTester tester) => onlineRoundScreen(
  tester,
  shotRound(
    GamePhase.voting,
  ).copyWith(submittedVoteCount: 2, voterIds: {'p1', 'p3'}),
  const {'p0': 20, 'p1': 10, 'p2': 0, 'p3': 20, 'p4': 0},
  tapKey: 'suspect-p2',
);

/// Results: all four others found Karim.
Future<void> resultScreen(WidgetTester tester) => onlineRoundScreen(
  tester,
  shotRound(
    GamePhase.results,
    votes: const {'p0': 'p2', 'p1': 'p2', 'p3': 'p2', 'p4': 'p2', 'p2': 'p1'},
  ),
  afterRoundTwo,
);

Future<void> podiumScreen(WidgetTester tester) async {
  shotView(tester);
  await tester.pumpWidget(
    galleryApp(
      shotsLight,
      GameOverView(
        players: shotFriends(finalScores),
        playerScores: finalScores,
        gameMode: 'online',
      ),
    ),
  );
  await tester.pump(const Duration(seconds: 1));
}

Future<void> waitingRoomScreen(WidgetTester tester) async {
  shotView(tester);
  final cubit = TestRoomCubit();
  addTearDown(cubit.close);
  await tester.pumpWidget(
    galleryApp(
      shotsLight,
      BlocProvider<RoomCubit>.value(
        value: cubit,
        child: WaitingRoomView(
          roomId: 'room-1',
          currentUserIdResolver: () => 'u0',
        ),
      ),
    ),
  );
  // The view first loads the room itself; the answer comes after that.
  await tester.pumpAndSettle();
  cubit.emitState(
    RoomDetailsLoaded(
      const Room(
        id: 'room-1',
        roomCode: '481902',
        hostId: 'u0',
        maxRounds: 3,
        maxPlayers: 6,
        roundDuration: 60,
        status: 'waiting',
        category: 'places',
        currentRound: 0,
        usedCharacterIds: [],
        gameMode: 'online',
      ),
      players: shotFriends(),
    ),
  );
  await tester.pump();
}
