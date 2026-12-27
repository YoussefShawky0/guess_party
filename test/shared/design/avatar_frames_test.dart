import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/core/services/game_feedback.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/chat/domain/entities/chat_message.dart';
import 'package:guess_party/features/cups/domain/entities/cup_detail.dart';
import 'package:guess_party/features/cups/presentation/views/widgets/cup_standing_row.dart';
import 'package:guess_party/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:guess_party/features/game/domain/entities/character.dart';
import 'package:guess_party/features/game/presentation/round/talk_table/seat_layout.dart';
import 'package:guess_party/features/game/presentation/round/talk_table/table_seat.dart';
import 'package:guess_party/features/game/presentation/round/voter_faces.dart';
import 'package:guess_party/features/game/presentation/views/widgets/local_role_reveal/role_reveal_card.dart';
import 'package:guess_party/features/home/presentation/cubit/home_cubit.dart';
import 'package:guess_party/features/home/presentation/shell/home_tab_bar.dart';
import 'package:guess_party/features/home/presentation/shell/shell_tab.dart';
import 'package:guess_party/features/home/presentation/views/widgets/profile/profile_stage.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/settings_account_card.dart';
import 'package:guess_party/features/room/domain/entities/room.dart';
import 'package:guess_party/features/room/presentation/views/widgets/players_list.dart';
import 'package:guess_party/features/stats/domain/entities/player_stats.dart';
import 'package:guess_party/features/stats/presentation/cubit/badge_summary_cubit.dart';
import 'package:guess_party/features/stats/presentation/views/stats_player.dart';
import 'package:guess_party/features/stats/presentation/views/widgets/stats_stage.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:guess_party/shared/widgets/chat_message_bubble.dart';

import '../../features/friends/views/friends_view_fakes.dart';
import '../../helpers/game_ui_helpers.dart';
import '../../helpers/stats_fakes.dart';

const _framed = [
  FrameId.laurel,
  FrameId.moon,
  FrameId.crown,
  FrameId.ice,
  FrameId.flowers,
  FrameId.royal,
];

final _frameImage = find.byWidgetPredicate(
  (widget) =>
      widget is Image &&
      widget.image is AssetImage &&
      (widget.image as AssetImage).assetName.startsWith('assets/frames/'),
);

Widget _app(Widget home, {required bool dark, required Locale locale}) =>
    RepositoryProvider<GameFeedback>.value(
      value: SilentGameFeedback(),
      child: MaterialApp(
        theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      ),
    );

void _phone(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 900);
  addTearDown(tester.view.reset);
}

/// Every frame sits centred on its face at 1.667 x the face.
void _expectFramesOnFaces(WidgetTester tester) {
  final avatars = find.byType(PlayerAvatar);
  for (var i = 0; i < avatars.evaluate().length; i++) {
    final avatar = avatars.at(i);
    final widget = tester.widget<PlayerAvatar>(avatar);
    final frame = find.descendant(of: avatar, matching: _frameImage);
    if (widget.frameId == FrameId.plain) {
      expect(frame, findsNothing);
      continue;
    }
    final face = tester.getRect(avatar);
    final rect = tester.getRect(frame);
    expect(face.width, moreOrLessEquals(widget.size));
    expect(face.height, moreOrLessEquals(widget.size));
    expect(rect.center, offsetMoreOrLessEquals(face.center, epsilon: .01));
    // With fitFrame the widget is the whole box and the frame ends at it.
    expect(
      rect.width,
      moreOrLessEquals(widget.fitFrame ? widget.size : widget.size * 640 / 384),
    );
  }
}

List<Rect> _frameRects(WidgetTester tester) => [
  for (final element in _frameImage.evaluate())
    tester.getRect(find.byWidget(element.widget)),
];

/// Nothing but the frames' own faces may sit inside a frame's box.
void _expectClear(WidgetTester tester, Iterable<Finder> others) {
  final frames = _frameRects(tester);
  expect(frames, isNotEmpty);
  for (var i = 0; i < frames.length; i++) {
    for (var j = i + 1; j < frames.length; j++) {
      expect(
        frames[i].deflate(.01).overlaps(frames[j]),
        isFalse,
        reason: '$i and $j: ${frames[i]} ${frames[j]}',
      );
    }
    for (final finder in others) {
      for (var n = 0; n < finder.evaluate().length; n++) {
        final rect = tester.getRect(finder.at(n));
        expect(
          frames[i].deflate(.01).overlaps(rect),
          isFalse,
          reason: '$i over $finder',
        );
      }
    }
  }
}

Player _player(int i, {String? name}) => Player(
  id: 'p$i',
  roomId: 'r',
  userId: 'u$i',
  username: name ?? 'Player $i',
  score: 0,
  isHost: i == 0,
);

class _Session extends Fake implements AuthSessionService {
  @override
  String? get currentUserId => 'u1';
  @override
  String get currentUsername => 'Shawky';
  @override
  String? get currentEmail => 'player@example.com';
  @override
  bool get isAnonymous => true;
  @override
  bool get isLegacyAccount => false;
  @override
  bool get needsPassword => false;
}

/// Frames fail to load, everything else loads as usual.
class _NoFrames extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) => key.startsWith('assets/frames/')
      ? Future.error(FlutterError('no frame'))
      : rootBundle.load(key);
}

void main() {
  setUpAll(loadGameFonts);

  group('FrameId', () {
    test('null and unknown ids are the plain frame', () {
      expect(FrameId.fromId(null), FrameId.plain);
      expect(FrameId.fromId(''), FrameId.plain);
      expect(FrameId.fromId('Laurel'), FrameId.plain);
      expect(FrameId.fromId('neon'), FrameId.plain);
      expect(FrameId.fromId('../crown'), FrameId.plain);
    });

    test('every name round-trips and has its 640 px picture', () {
      expect(FrameId.values.map((f) => f.name), [
        'plain',
        'laurel',
        'moon',
        'crown',
        'ice',
        'flowers',
        'royal',
      ]);
      for (final frame in FrameId.values) {
        expect(FrameId.fromId(frame.name), frame);
      }
      expect(FrameId.plain.asset, isNull);
      for (final frame in _framed) {
        final file = File(frame.asset!);
        expect(file.existsSync(), isTrue, reason: frame.asset);
        final bytes = file.readAsBytesSync();
        final data = ByteData.sublistView(bytes);
        // PNG header: width and height are big-endian at bytes 16 and 20.
        expect(data.getUint32(16), 640, reason: frame.asset);
        expect(data.getUint32(20), 640, reason: frame.asset);
      }
    });
  });

  group('PlayerAvatar frames', () {
    for (final dark in [false, true]) {
      for (final locale in [const Locale('ar'), const Locale('en')]) {
        for (final size in [29.0, 40.0, 52.0, 92.0]) {
          testWidgets(
            'all frames at $size, ${dark ? 'dark' : 'light'}, $locale',
            (tester) async {
              _phone(tester);
              await tester.pumpWidget(
                _app(
                  Center(
                    child: Wrap(
                      spacing: size,
                      runSpacing: size,
                      children: [
                        for (final frame in FrameId.values)
                          PlayerAvatar(
                            name: 'Sam',
                            size: size,
                            avatarId: 'a03',
                            frameId: frame,
                            showDot: frame == FrameId.crown,
                          ),
                      ],
                    ),
                  ),
                  dark: dark,
                  locale: locale,
                ),
              );
              expect(tester.takeException(), isNull);
              _expectFramesOnFaces(tester);
              expect(_frameRects(tester), hasLength(_framed.length));
            },
          );
        }
      }
    }

    testWidgets('plain is the avatar it always was', (tester) async {
      await tester.pumpWidget(
        _app(
          const Center(
            child: PlayerAvatar(name: 'Sam', avatarId: 'a03', size: 48),
          ),
          dark: false,
          locale: const Locale('en'),
        ),
      );
      expect(_frameImage, findsNothing);
      expect(
        find.descendant(
          of: find.byType(PlayerAvatar),
          matching: find.byType(Image),
        ),
        findsOneWidget,
      );
      expect(tester.getSize(find.byType(PlayerAvatar)), const Size(48, 48));
      expect(PlayerAvatar.roomFor(48, FrameId.plain), 0);
    });

    testWidgets('an unknown id draws no frame', (tester) async {
      await tester.pumpWidget(
        _app(
          Center(
            child: PlayerAvatar(
              name: 'Sam',
              size: 52,
              frameId: FrameId.fromId('from-the-future'),
            ),
          ),
          dark: false,
          locale: const Locale('en'),
        ),
      );
      expect(_frameImage, findsNothing);
    });

    testWidgets(
      'the frame cannot be touched, is silent, and the dot is on top',
      (tester) async {
        var taps = 0;
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          _app(
            Center(
              child: GestureDetector(
                onTap: () => taps++,
                child: const PlayerAvatar(
                  name: 'Sam',
                  size: 52,
                  frameId: FrameId.laurel,
                  showDot: true,
                ),
              ),
            ),
            dark: false,
            locale: const Locale('en'),
          ),
        );
        final image = tester.widget<Image>(_frameImage);
        expect(image.excludeFromSemantics, isTrue);
        final ignore = find.ancestor(
          of: _frameImage,
          matching: find.byType(IgnorePointer),
        );
        expect(tester.widget<IgnorePointer>(ignore.first).ignoring, isTrue);
        // Inside the face the tap still reaches the surroundings.
        await tester.tapAt(tester.getCenter(find.byType(PlayerAvatar)));
        expect(taps, 1);
        final stack = tester.widget<Stack>(
          find
              .descendant(
                of: find.byType(PlayerAvatar),
                matching: find.byType(Stack),
              )
              .first,
        );
        expect(stack.clipBehavior, Clip.none);
        final dot = stack.children.last;
        expect(
          (dot as PositionedDirectional).child.key,
          const Key('player-avatar-dot'),
        );
        final frame = stack.children.indexWhere(
          (child) => child is Positioned && child.child is IgnorePointer,
        );
        expect(frame, greaterThan(0), reason: 'the frame is above the face');
        expect(frame, lessThan(stack.children.length - 1));
        expect(
          find.descendant(
            of: find.byType(PlayerAvatar),
            matching: find.byType(Semantics),
          ),
          findsNothing,
          reason: 'the avatar adds no semantics of its own',
        );
        handle.dispose();
      },
    );

    testWidgets('a frame that fails to load shows nothing, the face stays', (
      tester,
    ) async {
      await tester.pumpWidget(
        DefaultAssetBundle(
          bundle: _NoFrames(),
          child: _app(
            const Center(
              child: PlayerAvatar(
                name: 'Sam',
                size: 52,
                avatarId: 'a03',
                frameId: FrameId.crown,
              ),
            ),
            dark: false,
            locale: const Locale('en'),
          ),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(
        find.descendant(of: _frameImage, matching: find.byType(RawImage)),
        findsNothing,
      );
      expect(tester.getSize(find.byType(PlayerAvatar)), const Size(52, 52));
      expect(find.byType(ClipOval), findsOneWidget);
    });
  });

  group('layouts with every frame', () {
    for (final dark in [false, true]) {
      for (final locale in [const Locale('ar'), const Locale('en')]) {
        final label = '${dark ? 'dark' : 'light'} $locale';
        final ar = locale.languageCode == 'ar';

        testWidgets('voter faces ($label)', (tester) async {
          _phone(tester);
          final players = [for (var i = 0; i < 6; i++) _player(i)];
          await tester.pumpWidget(
            _app(
              Scaffold(
                body: VoterFaces(
                  players: players,
                  voted: const {'p1', 'p3'},
                  frameOf: (player) =>
                      FrameId.values[players.indexOf(player) % 6],
                ),
              ),
              dark: dark,
              locale: locale,
            ),
          );
          expect(tester.takeException(), isNull);
          _expectFramesOnFaces(tester);
          _expectClear(tester, [find.textContaining('Player')]);
        });

        testWidgets('voter faces stay as they were when nobody has a frame', (
          tester,
        ) async {
          _phone(tester);
          final players = [for (var i = 0; i < 5; i++) _player(i)];
          await tester.pumpWidget(
            _app(
              Scaffold(body: VoterFaces(players: players, voted: null)),
              dark: dark,
              locale: locale,
            ),
          );
          expect(tester.getSize(find.byKey(const Key('voter-p0'))).width, 74);
          expect(
            tester.getSize(find.byType(PlayerAvatar).first),
            Size.square(64),
          );
          // 74 wide cells: 3 and 2, the old rows.
          expect(
            tester.getTopLeft(find.byKey(const Key('voter-p3'))).dy,
            greaterThan(
              tester.getTopLeft(find.byKey(const Key('voter-p0'))).dy,
            ),
          );
          expect(
            tester.getTopLeft(find.byKey(const Key('voter-p2'))).dy,
            tester.getTopLeft(find.byKey(const Key('voter-p0'))).dy,
          );
        });

        testWidgets('waiting room list ($label)', (tester) async {
          _phone(tester);
          final players = [
            for (var i = 0; i < 5; i++)
              _player(i, name: ar ? 'لاعب $i' : 'Sam $i'),
          ];
          await tester.pumpWidget(
            _app(
              Scaffold(
                body: Padding(
                  padding: const EdgeInsets.all(16),
                  child: PlayersList(
                    room: const Room(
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
                    ),
                    players: players,
                    frameOf: (player) =>
                        FrameId.values[1 + players.indexOf(player) % 5],
                  ),
                ),
              ),
              dark: dark,
              locale: locale,
            ),
          );
          expect(tester.takeException(), isNull);
          _expectFramesOnFaces(tester);
          // Neighbouring decorations may touch the ring of the next face
          // but never its name.
          final names = find.byWidgetPredicate(
            (w) => w is Text && (w.data ?? '').contains(ar ? 'لاعب' : 'Sam'),
          );
          for (final rect in _frameRects(tester)) {
            for (var n = 0; n < names.evaluate().length; n++) {
              expect(rect.overlaps(tester.getRect(names.at(n))), isFalse);
            }
          }
          // Neighbouring frames do not touch each other either.
          _expectClear(tester, const []);
        });

        testWidgets('chat bubble ($label)', (tester) async {
          _phone(tester);
          await tester.pumpWidget(
            _app(
              Scaffold(
                body: ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    for (final (i, frame) in _framed.indexed)
                      ChatMessageBubble(
                        message: ChatMessage(
                          id: 'm$i',
                          roomId: 'r',
                          roundId: 'x',
                          playerId: 'p$i',
                          username: 'Player $i',
                          content: ar ? 'أنا مش المتخفي' : 'It is not me',
                          createdAt: DateTime(2026),
                        ),
                        sender: _player(i),
                        isCurrentUser: false,
                        onLongPress: () {},
                        senderFrame: frame,
                      ),
                  ],
                ),
              ),
              dark: dark,
              locale: locale,
            ),
          );
          expect(tester.takeException(), isNull);
          _expectFramesOnFaces(tester);
          for (var i = 0; i < _framed.length; i++) {
            final frame = tester.getRect(
              find.descendant(
                of: find.byKey(Key('chat-avatar-m$i')),
                matching: _frameImage,
              ),
            );
            expect(
              frame.overlaps(
                tester.getRect(find.byKey(Key('chat-bubble-m$i'))),
              ),
              isFalse,
            );
          }
          // One frame never reaches into the message above or below.
          _expectClear(tester, const []);
        });

        testWidgets('cup standing row ($label)', (tester) async {
          _phone(tester);
          await tester.pumpWidget(
            _app(
              Scaffold(
                body: ListView(
                  children: [
                    for (final (i, frame) in _framed.indexed)
                      CupStandingRow(
                        member: CupMember(
                          frameId: frame,
                          id: 'c$i',
                          displayName: 'Player $i',
                          avatarId: 'a0${i + 1}',
                          isMe: i == 0,
                          active: true,
                          played: 3,
                          points: 120,
                          place: i + 1,
                          champion: i == 0,
                        ),
                      ),
                  ],
                ),
              ),
              dark: dark,
              locale: locale,
            ),
          );
          expect(tester.takeException(), isNull);
          _expectFramesOnFaces(tester);
          for (var i = 0; i < _framed.length; i++) {
            final frame = tester.getRect(
              find.descendant(
                of: find.byKey(Key('cup-member-c$i')),
                matching: _frameImage,
              ),
            );
            for (final key in ['place', 'name', 'points']) {
              expect(
                frame.overlaps(
                  tester.getRect(find.byKey(Key('cup-member-$key-c$i'))),
                ),
                isFalse,
                reason: '$key of $i',
              );
            }
          }
        });

        testWidgets('home tab bar ($label)', (tester) async {
          _phone(tester);
          for (final frame in _framed) {
            final home = HomeCubit(repository: FakeHomeRepository(fullUser));
            final badges = BadgeSummaryCubit(
              repository: FakeStatsRepository(statsFailure),
              store: FakeBadgeSummaryStore(),
              userId: 'u1',
            );
            final friends = FakeFriendsCubit();
            addTearDown(home.close);
            addTearDown(badges.close);
            addTearDown(friends.close);
            await tester.pumpWidget(
              _app(
                MultiBlocProvider(
                  providers: [
                    BlocProvider<HomeCubit>.value(value: home),
                    BlocProvider<BadgeSummaryCubit>.value(value: badges),
                    BlocProvider<FriendsCubit>.value(value: friends),
                  ],
                  child: Scaffold(
                    body: const SizedBox.expand(),
                    bottomNavigationBar: HomeTabBar(
                      selected: HomeTab.me,
                      onTap: (_) {},
                      frameId: frame,
                    ),
                  ),
                ),
                dark: dark,
                locale: locale,
              ),
            );
            expect(tester.takeException(), isNull, reason: '$frame');
            _expectFramesOnFaces(tester);
            final bar = tester.getRect(find.byKey(const Key('home-tab-bar')));
            final rect = tester.getRect(_frameImage);
            expect(rect.top, greaterThanOrEqualTo(bar.top), reason: '$frame');
            expect(
              rect.bottom,
              lessThanOrEqualTo(bar.bottom),
              reason: '$frame',
            );
            // The face stays 29 px.
            expect(tester.getSize(find.byType(PlayerAvatar)), Size.square(29));
          }
        });

        testWidgets('role reveal card ($label)', (tester) async {
          _phone(tester);
          for (final frame in _framed) {
            await tester.pumpWidget(
              _app(
                Scaffold(
                  body: Center(
                    child: SizedBox(
                      width: 300,
                      height: 420,
                      child: RoleRevealCard(
                        player: _player(1, name: ar ? 'سامي' : 'Sam'),
                        isImposter: false,
                        isTablet: false,
                        character: const Character(
                          id: 'c',
                          name: 'Cat',
                          emoji: 'x',
                          category: 'animals',
                          difficulty: 'easy',
                          isActive: true,
                        ),
                        frameId: frame,
                      ),
                    ),
                  ),
                ),
                dark: dark,
                locale: locale,
              ),
            );
            expect(tester.takeException(), isNull, reason: '$frame');
            _expectFramesOnFaces(tester);
            final card = tester.getRect(
              find.byKey(const Key('reveal-card-face')),
            );
            final rect = tester.getRect(_frameImage);
            expect(card.contains(rect.topLeft), isTrue, reason: '$frame');
            expect(card.contains(rect.bottomRight), isTrue, reason: '$frame');
            _expectClear(tester, [find.text(ar ? 'سامي' : 'Sam')]);
          }
        });

        testWidgets('table seat ($label)', (tester) async {
          _phone(tester);
          final layout = seatLayout(
            count: 5,
            width: 360,
            cardHeight: 30,
            direction: ar ? TextDirection.rtl : TextDirection.ltr,
          );
          Future<Rect> pumpSeat(FrameId frame) async {
            await tester.pumpWidget(
              _app(
                Scaffold(
                  body: Stack(
                    children: [
                      Positioned.fromRect(
                        rect:
                            TableSeat.cornerOf(layout.seats[2]) &
                            TableSeat.sizeOf(layout.seats[2]),
                        child: TableSeat(
                          player: _player(2),
                          seat: layout.seats[2],
                          frameId: frame,
                        ),
                      ),
                    ],
                  ),
                ),
                dark: dark,
                locale: locale,
              ),
            );
            expect(tester.takeException(), isNull, reason: '$frame');
            return tester.getRect(find.byType(PlayerAvatar));
          }

          final plainFace = await pumpSeat(FrameId.plain);
          final ringColors = find.byWidgetPredicate(
            (w) =>
                w is Container &&
                w.decoration is BoxDecoration &&
                ((w.decoration! as BoxDecoration).border?.top.color ==
                    AppColors.sceneInk),
          );
          expect(ringColors, findsOneWidget);
          for (final frame in _framed) {
            // The ring goes and the face shrinks: the frame ends where the ring
            // ended, so the seat keeps its size and cannot reach past it.
            final box = await pumpSeat(frame);
            expect(
              box,
              plainFace.inflate(4.5 * layout.seats[2].scale),
              reason: '$frame',
            );
            expect(ringColors, findsNothing, reason: '$frame');
            _expectFramesOnFaces(tester);
          }
        });

        testWidgets('profile stage ($label)', (tester) async {
          _phone(tester);
          final ring = find.byWidgetPredicate(
            (w) =>
                w is Container &&
                w.decoration is BoxDecoration &&
                (w.decoration! as BoxDecoration).color == Colors.white,
          );
          for (final frame in [FrameId.plain, ..._framed]) {
            await tester.pumpWidget(
              _app(
                Scaffold(
                  body: SingleChildScrollView(
                    child: ProfileStage(
                      userInfo: fullUser,
                      friendCode: 'ABCD2345',
                      onEditAvatar: () {},
                      frameId: frame,
                    ),
                  ),
                ),
                dark: dark,
                locale: locale,
              ),
            );
            expect(tester.takeException(), isNull, reason: '$frame');
            expect(
              tester.getSize(find.byType(PlayerAvatar)),
              const Size.square(100),
            );
            if (frame == FrameId.plain) {
              expect(ring, findsOneWidget);
              expect(_frameImage, findsNothing);
              continue;
            }
            expect(ring, findsNothing, reason: 'the frame replaces the ring');
            _expectFramesOnFaces(tester);
            final stage = tester.getRect(find.byType(ProfileStage));
            final rect = tester.getRect(_frameImage);
            expect(rect.top, greaterThanOrEqualTo(stage.top), reason: '$frame');
            _expectClear(tester, [find.text('Sam')]);
          }
        });

        testWidgets('stats stage ($label)', (tester) async {
          _phone(tester);
          for (final frame in [FrameId.plain, ..._framed]) {
            await tester.pumpWidget(
              _app(
                Scaffold(
                  body: StatsStage(
                    stats: PlayerStats.empty,
                    onBack: () {},
                    player: const StatsPlayer(
                      name: 'Sam',
                      id: 'u1',
                      avatarId: 'a03',
                    ),
                    frameId: frame,
                  ),
                ),
                dark: dark,
                locale: locale,
              ),
            );
            expect(tester.takeException(), isNull, reason: '$frame');
            expect(
              tester.getSize(find.byType(PlayerAvatar)),
              const Size.square(84),
            );
            if (frame == FrameId.plain) {
              expect(_frameImage, findsNothing);
              continue;
            }
            _expectFramesOnFaces(tester);
            final stage = tester.getRect(find.byType(StatsStage));
            final rect = tester.getRect(_frameImage);
            expect(rect.left, greaterThanOrEqualTo(stage.left));
            expect(rect.right, lessThanOrEqualTo(stage.right));
            expect(rect.bottom, lessThanOrEqualTo(stage.bottom));
            _expectClear(tester, [find.text('Sam')]);
          }
        });

        testWidgets('settings account card ($label)', (tester) async {
          _phone(tester);
          for (final frame in [FrameId.plain, ..._framed]) {
            await tester.pumpWidget(
              _app(
                Scaffold(
                  body: Padding(
                    padding: const EdgeInsets.all(16),
                    child: SettingsAccountCard(
                      session: _Session(),
                      onSecure: () {},
                      avatarId: 'a03',
                      frameId: frame,
                    ),
                  ),
                ),
                dark: dark,
                locale: locale,
              ),
            );
            expect(tester.takeException(), isNull, reason: '$frame');
            expect(
              tester.getSize(find.byType(PlayerAvatar)),
              const Size.square(60),
            );
            if (frame == FrameId.plain) {
              expect(_frameImage, findsNothing);
              continue;
            }
            _expectFramesOnFaces(tester);
            _expectClear(tester, [
              find.text('Shawky'),
              find.byKey(const Key('settings-secure')),
            ]);
          }
        });
      }
    }
  });

  testWidgets('the frames are real pictures, not blank', (tester) async {
    await tester.runAsync(() async {
      for (final frame in _framed) {
        final data = await rootBundle.load(frame.asset!);
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        final image = (await codec.getNextFrame()).image;
        expect([image.width, image.height], [640, 640], reason: frame.name);
        final bytes = (await image.toByteData())!;
        int alpha(int x, int y) => bytes.getUint8((y * 640 + x) * 4 + 3);
        // The face stays open and the band around it is drawn.
        expect(alpha(320, 320), 0, reason: frame.name);
        expect(
          [for (var x = 0; x < 640; x++) alpha(x, 320)].any((a) => a > 0),
          isTrue,
          reason: frame.name,
        );
        image.dispose();
        codec.dispose();
      }
    });
  });
}
