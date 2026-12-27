import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:guess_party/shared/widgets/chat_message_bubble.dart';

import '../../features/friends/views/friends_view_fakes.dart';
import '../../helpers/game_ui_helpers.dart';
import '../../helpers/stats_fakes.dart';

/// Not a test of behaviour: it draws the real widgets with every frame into
/// `build/design-review/frames-widgets.png` so they can be compared with the
/// approved drawings. Run it with `FRAMES_SHEET=1`.
const _framed = [
  FrameId.laurel,
  FrameId.moon,
  FrameId.crown,
  FrameId.ice,
  FrameId.flowers,
];
const _faces = ['a18', 'a12', 'a37', 'a08', 'a24'];
const _names = ['ياسر', 'يارا', 'زياد', 'منى', 'شوقي'];

class _Session extends Fake implements AuthSessionService {
  @override
  String? get currentUserId => 'u1';
  @override
  String get currentUsername => 'يوسف';
  @override
  String? get currentEmail => 'player@example.com';
  @override
  bool get isAnonymous => true;
  @override
  bool get isLegacyAccount => false;
  @override
  bool get needsPassword => false;
}

Player _player(int i) => Player(
  id: 'p$i',
  roomId: 'r',
  userId: 'u$i',
  username: _names[i % 5],
  score: 0,
  isHost: i == 0,
  avatarId: _faces[i % 5],
);

FrameId _frameOf(Player player) =>
    _framed[int.parse(player.id.substring(1)) % 5];

Widget _cell(String title, bool dark, Widget child, {double width = 340}) {
  final theme = dark ? AppTheme.darkTheme : AppTheme.lightTheme;
  return Theme(
    data: theme,
    child: Builder(
      builder: (context) => Container(
        width: width,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: TextStyle(
                color: AppColors.of(context).textSecondary,
                fontFamily: 'BalooBhaijaan2',
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 6),
            child,
          ],
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(loadGameFonts);

  testWidgets(
    'contact sheet of the real widgets with every frame',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1100, 6000);
      addTearDown(tester.view.reset);

      final players = [for (var i = 0; i < 5; i++) _player(i)];
      final layout = seatLayout(
        count: 5,
        width: 320,
        cardHeight: 30,
        direction: TextDirection.rtl,
      );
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

      Widget cells(bool dark) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cell(
            'big and small, 29 40 52 92',
            dark,
            Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final (i, frame) in _framed.indexed) ...[
                  Padding(
                    padding: const EdgeInsets.all(30),
                    child: PlayerAvatar(
                      name: 'x',
                      size: 92,
                      avatarId: _faces[i],
                      frameId: frame,
                    ),
                  ),
                  for (final size in [52.0, 40.0, 29.0])
                    Padding(
                      padding: EdgeInsets.all(size / 3 + 2),
                      child: PlayerAvatar(
                        name: 'x',
                        size: size,
                        avatarId: _faces[i],
                        frameId: frame,
                      ),
                    ),
                ],
                const Padding(
                  padding: EdgeInsets.all(30),
                  child: PlayerAvatar(name: 'x', size: 92, avatarId: 'a49'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _cell(
            'voter faces',
            dark,
            VoterFaces(
              players: [for (var i = 0; i < 6; i++) _player(i)],
              voted: const {'p1', 'p3'},
              frameOf: _frameOf,
            ),
          ),
          const SizedBox(height: 10),
          _cell(
            'waiting room',
            dark,
            PlayersList(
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
              frameOf: _frameOf,
            ),
          ),
          const SizedBox(height: 10),
          _cell(
            'chat',
            dark,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, frame) in _framed.take(3).indexed)
                  ChatMessageBubble(
                    message: ChatMessage(
                      id: 'm$i',
                      roomId: 'r',
                      roundId: 'x',
                      playerId: 'p$i',
                      username: _names[i],
                      content: 'أنا مش المتخفي',
                      createdAt: DateTime(2026),
                    ),
                    sender: players[i],
                    isCurrentUser: false,
                    onLongPress: () {},
                    senderFrame: frame,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _cell(
            'cup standings',
            dark,
            Column(
              children: [
                for (final (i, frame) in _framed.indexed)
                  CupStandingRow(
                    member: CupMember(
                      frameId: frame,
                      id: 'c$i',
                      displayName: _names[i],
                      avatarId: _faces[i],
                      isMe: i == 0,
                      active: true,
                      played: 3,
                      points: 120 - i * 7,
                      place: i + 1,
                      champion: i == 0,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _cell(
            'tab bar, one per frame',
            dark,
            Column(
              children: [
                for (final frame in _framed)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: MultiBlocProvider(
                      providers: [
                        BlocProvider<HomeCubit>.value(value: home),
                        BlocProvider<BadgeSummaryCubit>.value(value: badges),
                        BlocProvider<FriendsCubit>.value(value: friends),
                      ],
                      child: HomeTabBar(
                        selected: HomeTab.me,
                        onTap: (_) {},
                        frameId: frame,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _cell(
            'role card, table',
            dark,
            Column(
              children: [
                SizedBox(
                  height: 150,
                  child: RoleRevealCard(
                    player: players[2],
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
                    frameId: FrameId.crown,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  height: layout.height,
                  width: 320,
                  color: AppColors.stageTalk,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (final (i, seat) in layout.seats.indexed)
                        Positioned.fromRect(
                          rect:
                              TableSeat.cornerOf(seat) & TableSeat.sizeOf(seat),
                          child: TableSeat(
                            player: players[i],
                            seat: seat,
                            frameId: _framed[i],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _cell(
            'Me, stats, settings',
            dark,
            Column(
              children: [
                ProfileStage(
                  userInfo: fullUser,
                  friendCode: 'ABCD2345',
                  onEditAvatar: () {},
                  frameId: FrameId.laurel,
                ),
                const SizedBox(height: 6),
                StatsStage(
                  stats: PlayerStats.empty,
                  onBack: () {},
                  player: const StatsPlayer(
                    name: 'يوسف',
                    id: 'u1',
                    avatarId: 'a03',
                  ),
                  frameId: FrameId.ice,
                ),
                const SizedBox(height: 6),
                Container(
                  color: AppColors.stageTalk,
                  padding: const EdgeInsets.all(12),
                  child: SettingsAccountCard(
                    session: _Session(),
                    onSecure: () {},
                    avatarId: 'a03',
                    frameId: FrameId.flowers,
                  ),
                ),
              ],
            ),
          ),
        ],
      );

      final boundary = GlobalKey();
      await tester.pumpWidget(
        RepositoryProvider<GameFeedback>.value(
          value: SilentGameFeedback(),
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            locale: const Locale('ar'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              backgroundColor: const Color(0xFF0B1728),
              body: Align(
                alignment: Alignment.topCenter,
                child: RepaintBoundary(
                  key: boundary,
                  child: Container(
                    color: const Color(0xFF0B1728),
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        cells(true),
                        const SizedBox(width: 20),
                        cells(false),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final context = tester.element(find.byType(Scaffold));
      await tester.runAsync(() async {
        for (final id in [..._faces, 'a03', 'a49']) {
          await precacheImage(AssetImage(AvatarCatalog.assetFor(id)), context);
        }
        for (final frame in _framed) {
          await precacheImage(AssetImage(frame.asset!), context);
        }
      });
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.runAsync(() async {
        final render =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await render.toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final file = File('build/design-review/frames-widgets.png');
        file.parent.createSync(recursive: true);
        file.writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
      });
    },
    skip: Platform.environment['FRAMES_SHEET'] == null,
  );
}
