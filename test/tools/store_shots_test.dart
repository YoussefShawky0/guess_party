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
import 'package:guess_party/features/home/domain/entities/user_info.dart';
import 'package:guess_party/features/room/domain/entities/room.dart';
import 'package:guess_party/features/room/presentation/cubit/room_cubit.dart';
import 'package:guess_party/features/room/presentation/views/waiting_room_view.dart';

import '../features/room/presentation/views/create_room_test_support.dart';
import '../features/room/presentation/views/waiting_room_view_test.dart'
    show TestRoomCubit;
import '../helpers/game_test_fixtures.dart';
import '../helpers/home_view_harness.dart';
import '../helpers/online_round_helpers.dart';
import 'theme_gallery_support.dart';

/// Not a test of behaviour: it draws the real screens of ONE round, in the
/// light theme, as raw material for the Google Play pictures: 1170x2532
/// (390x844 logical at pixel ratio 3) into `build/store-shots/<lang>/<name>.png`.
/// Run it with `STORE_SHOTS=ar` or `STORE_SHOTS=en`; any other value skips it.
///
/// The round: five friends play "The Pyramids" (places); Karim is the
/// imposter and the group catches him.

final String? _lang = Platform.environment['STORE_SHOTS'];
final bool _enabled = _lang == 'ar' || _lang == 'en';

const double _ratio = 3;
const _faces = ['a02', 'a14', 'a28', 'a37', 'a07'];
const _names = {
  'ar': ['شوقي', 'يارا', 'كريم', 'منى', 'هاني'],
  'en': ['Sam', 'Yara', 'Karim', 'Mona', 'Hany'],
};

/// `places`, with its own drawing (it is in `wordPictureIds`).
const _pyramids = Character(
  id: '57686c9d-8e30-4a75-8455-36ca0434337c',
  name: 'الأهرامات',
  nameEn: 'The Pyramids',
  emoji: '🛕',
  category: 'places',
  difficulty: 'easy',
  isActive: true,
);

/// Karim, p2, is the imposter; p0 (the host) is whose phone it is.
const _imposter = 'p2';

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

List<Player> _friends([Map<String, int> scores = const {}]) => [
  for (var i = 0; i < 5; i++)
    Player(
      id: 'p$i',
      roomId: 'room-1',
      userId: 'u$i',
      username: _names[_lang]![i],
      score: scores['p$i'] ?? 0,
      isHost: i == 0,
      avatarId: _faces[i],
    ),
];

/// After round 2 of 3: Karim (p2) is caught, all four others found him.
const _afterRoundTwo = {'p0': 20, 'p1': 20, 'p2': 0, 'p3': 30, 'p4': 10};

/// After round 3: Sam (p0) escaped as the imposter.
const _finalScores = {'p0': 40, 'p1': 20, 'p2': 0, 'p3': 30, 'p4': 10};

RoundInfo _round(GamePhase phase, {Map<String, String?> votes = const {}}) =>
    onlineRound(
      roundNumber: 2,
      phase: phase,
      character: _pyramids,
      imposterId: _imposter,
      required: 5,
      votes: votes,
    ).copyWith(
      phaseEndTime: phase2Clock.after(const Duration(seconds: 47)),
      imposterRevealed: phase == GamePhase.results,
    );

class _RevealRepository implements GameRepository {
  @override
  Future<Either<Failure, LocalRoleRevealData>> getLocalRoleRevealData({
    required String roomId,
  }) async => Right(
    LocalRoleRevealData(
      roundId: 'round-1',
      imposterPlayerId: _imposter,
      character: _pyramids,
      players: _friends(),
    ),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

/// A game cubit that shows what it is given.
GameLoaded _state(RoundInfo round, Map<String, int> scores) => onlineLoaded(
  round: round,
  playerCount: 5,
  players: _friends(scores),
  scores: scores,
  totalRounds: 3,
);

/// Phone view at pixel ratio 3, with the insets of a phone.
void _storeView(WidgetTester tester) => galleryView(tester, scale: _ratio);

/// Decodes every picture on screen, so the capture does not catch one half
/// loaded.
Future<void> _decodeShownImages(WidgetTester tester) async {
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

/// Lets the entry animations finish, decodes the pictures, writes the PNG.
Future<void> _shot(
  WidgetTester tester,
  String name, {
  Duration wait = const Duration(milliseconds: 1500),
}) async {
  await tester.pump(wait);
  await _decodeShownImages(tester);
  await tester.pump(const Duration(milliseconds: 100));
  expect(tester.takeException(), isNull);
  final image = await galleryCapture(tester);
  expect(image.width, 1170);
  expect(image.height, 2532);
  await tester.runAsync(() async {
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/store-shots/$_lang/$name.png');
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(bytes!.buffer.asUint8List());
    image.dispose();
  });
  await tester.pumpWidget(const SizedBox.shrink());
}

/// Shared-Device role cards: [index] is who holds the phone; [open] is the
/// card turned over and scratched.
Future<void> _roleCard(
  WidgetTester tester, {
  required int index,
  required bool open,
}) async {
  _storeView(tester);
  final cubit = LocalRoleRevealCubit(repository: _RevealRepository());
  addTearDown(cubit.close);
  await tester.pumpWidget(
    galleryApp(
      true,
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
    if (i == index && !open) break;
    await tester.tap(action);
    await tester.pumpAndSettle();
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

Future<void> _onlineRound(
  WidgetTester tester,
  RoundInfo round,
  Map<String, int> scores, {
  FakeChatRepository? chat,
  String? tapKey,
}) async {
  _storeView(tester);
  final state = _state(round, scores);
  final repository = chat ?? FakeChatRepository();
  addTearDown(repository.incoming.close);
  await tester.pumpWidget(
    onlineRoundApp(
      cubit: FakeGameCubit(state),
      chat: repository,
      locale: galleryLocale,
      brightness: Brightness.light,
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

void main() {
  group('store shots', skip: !_enabled, () {
    setUpAll(() async {
      galleryLocale = Locale(_lang!);
      await loadGalleryAssets(scale: _ratio);
    });

    testWidgets('imposter_card', (tester) async {
      await _roleCard(tester, index: 2, open: true);
      await _shot(tester, 'imposter_card');
    });

    testWidgets('word_card', (tester) async {
      await _roleCard(tester, index: 1, open: true);
      await _shot(tester, 'word_card');
    });

    testWidgets('pass_phone', (tester) async {
      await _roleCard(tester, index: 1, open: false);
      await _shot(tester, 'pass_phone');
    });

    testWidgets('hints', (tester) async {
      final lines = _chat[_lang]!;
      // Yara, Mona, Karim (the vague one), Hany; Sam is the phone's owner.
      const speakers = [1, 3, 2, 4];
      final names = _names[_lang]!;
      final chat = FakeChatRepository(
        messages: [
          for (var i = 0; i < lines.length; i++)
            chatMessageFrom(
              'm$i',
              'p${speakers[i]}',
              names[speakers[i]],
              lines[i],
              createdAt: phase2Clock.now.subtract(
                Duration(seconds: 40 - i * 10),
              ),
            ),
        ],
      );
      await _onlineRound(tester, _round(GamePhase.hints), const {
        'p0': 20,
        'p1': 10,
        'p2': 0,
        'p3': 20,
        'p4': 0,
      }, chat: chat);
      await _shot(tester, 'hints');
    });

    testWidgets('vote', (tester) async {
      await _onlineRound(
        tester,
        _round(
          GamePhase.voting,
        ).copyWith(submittedVoteCount: 2, voterIds: {'p1', 'p3'}),
        const {'p0': 20, 'p1': 10, 'p2': 0, 'p3': 20, 'p4': 0},
        tapKey: 'suspect-p2',
      );
      await _shot(tester, 'vote');
    });

    testWidgets('result', (tester) async {
      await _onlineRound(
        tester,
        _round(
          GamePhase.results,
          votes: const {
            'p0': 'p2',
            'p1': 'p2',
            'p3': 'p2',
            'p4': 'p2',
            'p2': 'p1',
          },
        ),
        _afterRoundTwo,
      );
      await _shot(tester, 'result');
    });

    testWidgets('podium', (tester) async {
      _storeView(tester);
      await tester.pumpWidget(
        galleryApp(
          true,
          GameOverView(
            players: _friends(_finalScores),
            playerScores: _finalScores,
            gameMode: 'online',
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      await _shot(tester, 'podium', wait: const Duration(seconds: 2));
    });

    testWidgets('waiting_room', (tester) async {
      _storeView(tester);
      final cubit = TestRoomCubit();
      addTearDown(cubit.close);
      await tester.pumpWidget(
        galleryApp(
          true,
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
          players: _friends(),
        ),
      );
      await tester.pump();
      await _shot(tester, 'waiting_room', wait: const Duration(seconds: 1));
    });

    testWidgets('categories', (tester) async {
      await pumpCreateRoom(
        tester,
        locale: galleryLocale,
        theme: galleryTheme(true),
        size: galleryPhone,
        username: _names[_lang]![0],
      );
      _storeView(tester);
      await tester.pump(const Duration(milliseconds: 500));
      await openAllCategories(tester);
      await _shot(tester, 'categories');
    });

    testWidgets('home', (tester) async {
      await pumpHome(
        tester,
        size: galleryPhone,
        topInset: galleryInsets.top,
        locale: galleryLocale,
        light: true,
        user: UserInfo(
          id: 'u0',
          username: _names[_lang]![0],
          isAnonymous: false,
          email: null,
          isLegacyAccount: false,
          avatarId: _faces[0],
        ),
      );
      _storeView(tester);
      await _shot(tester, 'home', wait: const Duration(milliseconds: 200));
    });
  });
}
