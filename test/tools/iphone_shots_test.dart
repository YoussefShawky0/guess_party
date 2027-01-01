import 'dart:io';

import 'package:dartz/dartz.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/features/arena/presentation/views/arena_view.dart';
import 'package:guess_party/features/challenges/presentation/cubit/challenges_cubit.dart';
import 'package:guess_party/features/cups/domain/entities/cup_summary.dart';
import 'package:guess_party/features/cups/presentation/cubit/cups_cubit.dart';
import 'package:guess_party/features/friends/domain/entities/friend_person.dart';
import 'package:guess_party/features/friends/domain/entities/friends_overview.dart';
import 'package:guess_party/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:guess_party/features/friends/presentation/views/friends_view.dart';
import 'package:guess_party/features/game/presentation/cubit/game_cubit.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/presentation/views/local_mode_game_screen.dart';
import 'package:guess_party/features/home/domain/entities/user_info.dart';
import 'package:guess_party/features/home/presentation/views/profile_view.dart';
import 'package:guess_party/features/room/presentation/cubit/room_cubit.dart';
import 'package:guess_party/features/room/presentation/views/join_room_view.dart';
import 'package:guess_party/features/season/presentation/views/road_view.dart';
import 'package:guess_party/features/stats/domain/badge_summary.dart';
import 'package:guess_party/features/stats/domain/entities/player_stats.dart';
import 'package:guess_party/features/stats/presentation/cubit/player_stats_cubit.dart';
import 'package:guess_party/features/stats/presentation/views/stats_player.dart';
import 'package:guess_party/features/stats/presentation/views/stats_view.dart';

import '../features/challenges/challenges_test_data.dart';
import '../features/cups/cups_test_data.dart';
import '../features/friends/views/friends_view_fakes.dart';
import '../features/room/presentation/views/create_room_test_support.dart';
import '../features/room/presentation/views/waiting_room_view_test.dart'
    show TestRoomCubit;
import '../features/store/fake_avatar_trial_service.dart';
import '../features/store/fake_store_service.dart';
import '../helpers/home_view_harness.dart';
import '../helpers/online_round_helpers.dart';
import '../helpers/recording_analytics.dart';
import '../helpers/season_fakes.dart';
import '../helpers/stats_fakes.dart';
import 'shots_story.dart';
import 'theme_gallery_game_screens.dart';
import 'theme_gallery_home_screens.dart';
import 'theme_gallery_season_screens.dart';
import 'theme_gallery_support.dart';

/// Not a test of behaviour: it draws the real screens of the store round (see
/// `shots_story.dart`) exactly as an iPhone 16 Pro shows them: 402x874 logical at pixel ratio 3 = 1206x2622, top inset 62, bottom
/// 34, and the iOS look. No island, status bar or home indicator: another
/// script adds them. PNGs go to `build/iphone-shots/<lang>/<name>.png`.
/// Run it with `IPHONE_SHOTS=ar` or `IPHONE_SHOTS=en`; otherwise it skips.
/// `IPHONE_DARK=1` draws the dark theme into `build/iphone-shots-dark`.

final String? _lang = Platform.environment['IPHONE_SHOTS'];
final bool _dark = Platform.environment['IPHONE_DARK'] != null;
final bool _enabled = _lang == 'ar' || _lang == 'en';

/// Sam, the owner of the phone.
UserInfo get _me => UserInfo(
  id: 'u0',
  username: shotNames[0],
  isAnonymous: false,
  email: null,
  isLegacyAccount: false,
  avatarId: shotFaces[0],
);

/// Sam's numbers: the Me page and the badges page tell the same story (12
/// games, 5 won; first game, regular and master of disguise are unlocked).
const _stats = PlayerStats(
  gamesPlayed: 12,
  gamesWon: 5,
  roundsPlayed: 40,
  roundsAsImposter: 9,
  imposterEscapes: 5,
  correctVotes: 15,
);
const _summary = BadgeSummary(
  unlocked: 3,
  total: 6,
  gamesPlayed: 12,
  gamesWon: 5,
);

/// Takes the code and does nothing with it, so the screen stays as typed.
class _QuietJoinCubit extends TestRoomCubit {
  @override
  Future<void> joinRoom({
    required String roomCode,
    required String username,
  }) async {}
}

class _MySession implements AuthSessionService {
  @override
  String get currentUsername => shotNames[0];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A shot drawn the way an iPhone draws: the iOS look is on while the test
/// body runs and is off again before the test ends.
void _iphone(String name, Future<void> Function(WidgetTester tester) body) {
  testWidgets(name, (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      await body(tester);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}

final _problems = <String>[];

/// Writes the PNG and notes any text in the wrong language.
Future<void> _shot(
  WidgetTester tester,
  String name, {
  Duration wait = const Duration(milliseconds: 1500),
}) => shot(
  tester,
  name,
  wait: wait,
  onTexts: (texts) {
    final arabic = RegExp(r'[؀-ۿ]');
    final latin = RegExp(r'[A-Za-z]{2,}');
    // A friend code is letters and digits in every language.
    final code = RegExp(r'^[A-Z0-9]{4}-?[A-Z0-9]{4}$');
    for (final text in texts) {
      if (_lang == 'en' && arabic.hasMatch(text)) {
        _problems.add('$name: Arabic text "$text"');
      }
      if (_lang == 'ar' && latin.hasMatch(text) && !code.hasMatch(text)) {
        _problems.add('$name: Latin text "$text"');
      }
      // Player 2 of 5 and Player 3 name are the app's own labels.
      if (RegExp(r'Player \d').hasMatch(text) &&
          !RegExp(r'^Player \d+ (name|of \d+)$').hasMatch(text)) {
        _problems.add('$name: "$text"');
      }
    }
    File('$shotsRoot-texts/$_lang/$name.txt')
      ..parent.createSync(recursive: true)
      ..writeAsStringSync(texts.join('\n'));
  },
);

/// Shared-Device round, the phone in the middle of talking or voting.
Future<void> _oneRoundPhone(WidgetTester tester, GamePhase phase) async {
  shotView(tester);
  final round = shotRound(
    phase,
    votes: phase == GamePhase.voting ? const {'p0': 'p2'} : const {},
  );
  final loaded = onlineLoaded(
    round: round,
    playerCount: 5,
    players: shotFriends(),
    scores: const {'p0': 20, 'p1': 10, 'p2': 0, 'p3': 20, 'p4': 0},
  );
  final cubit = ShownGameCubit(
    GameLoaded(loaded.gameState.copyWith(gameMode: 'local')),
  );
  addTearDown(cubit.close);
  await tester.pumpWidget(
    galleryApp(
      shotsLight,
      BlocProvider<GameCubit>.value(
        value: cubit,
        child: LocalModeGameScreen(
          roomId: 'room-1',
          session: GalleryUserSession(),
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 600));
}

Future<void> _joinRoom(WidgetTester tester) async {
  shotView(tester);
  final cubit = _QuietJoinCubit();
  addTearDown(cubit.close);
  await tester.pumpWidget(
    galleryApp(
      shotsLight,
      BlocProvider<RoomCubit>.value(
        value: cubit,
        child: JoinRoomView(session: _MySession()),
      ),
    ),
  );
  await tester.pump();
  await tester.enterText(find.byType(TextField), '481902');
  await tester.pump();
}

/// The friends of the story: everyone but Sam.
FriendsOverview _overview() => FriendsOverview(
  myFriendCode: 'K7M2Q9XD',
  friends: [
    for (var i = 1; i < 5; i++)
      FriendPerson(
        userId: 'u$i',
        displayName: shotNames[i],
        avatarId: shotFaces[i],
      ),
  ],
);

CupSummary _cup(String name, {required bool done}) => CupSummary(
  id: done ? 'cup-2' : 'cup-1',
  name: name,
  endsIn: done ? Duration.zero : const Duration(days: 2, hours: 5),
  members: 5,
  games: done ? 6 : 3,
  place: done ? 1 : 2,
  champion: done,
);

void main() {
  group('iphone shots', skip: !_enabled, () {
    setUpAll(() async {
      galleryIphone = true;
      galleryScale = 3;
      shotsLang = _lang!;
      shotsLight = !_dark;
      shotsRoot = 'build/iphone-shots${_dark ? '-dark' : ''}';
      shotsPixels = const Size(1206, 2622);
      galleryLocale = Locale(_lang!);
      await loadGalleryAssets(scale: 3);
    });

    tearDownAll(() {
      if (_problems.isNotEmpty) {
        debugPrint('LANGUAGE PROBLEMS:\n${_problems.join('\n')}');
      }
    });

    _iphone('01-home', (tester) async {
      await pumpHome(
        tester,
        size: galleryPhone,
        topInset: galleryInsets.top,
        locale: galleryLocale,
        light: shotsLight,
        user: _me,
      );
      shotView(tester);
      await _shot(tester, '01-home', wait: const Duration(milliseconds: 200));
    });

    Future<void> createRoom(WidgetTester tester, {StoreService? store}) async {
      await pumpCreateRoom(
        tester,
        storeService: store,
        locale: galleryLocale,
        theme: galleryTheme(shotsLight),
        size: galleryPhone,
        username: shotNames[0],
      );
      shotView(tester);
      await tester.pump(const Duration(milliseconds: 500));
    }

    _iphone('02-create-room', (tester) async {
      await createRoom(tester);
      await _shot(tester, '02-create-room');
    });

    _iphone('03-categories', (tester) async {
      await createRoom(tester);
      await openAllCategories(tester);
      await _shot(tester, '03-categories');
    });

    _iphone('04-who-plays', (tester) async {
      // The friends wear animal and disguise faces: the account owns the packs.
      await createRoom(
        tester,
        store: FakeStoreService(
          availableSnapshot(owned: {StoreProduct.partyPass}),
        ),
      );
      await goToRoster(tester);
      // The roster starts with four rows; the fifth friend needs one more.
      await tester.ensureVisible(find.byKey(const Key('roster-add-player')));
      await tester.tap(find.byKey(const Key('roster-add-player')));
      await tester.pumpAndSettle();
      await typeNames(tester, shotNames);
      // The seats start with default faces; the friends wear their own.
      for (var i = 0; i < shotFaces.length; i++) {
        await tester.tap(find.byKey(Key('local-avatar-$i')));
        await tester.pumpAndSettle();
        final option = find.byKey(Key('avatar-option-${shotFaces[i]}'));
        await tester.scrollUntilVisible(
          option,
          300,
          scrollable: find
              .descendant(
                of: find.byType(BottomSheet),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pump();
        await tester.tap(option);
        await tester.pumpAndSettle();
      }
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump(const Duration(milliseconds: 300));
      await _shot(tester, '04-who-plays');
    });

    _iphone('05-pass-phone', (tester) async {
      await roleCard(tester, index: 1, stage: RoleCardStage.pass);
      await _shot(tester, '05-pass-phone');
    });

    _iphone('06-hidden-card', (tester) async {
      await roleCard(tester, index: 1, stage: RoleCardStage.hidden);
      await _shot(tester, '06-hidden-card');
    });

    _iphone('07-word-card', (tester) async {
      await roleCard(tester, index: 1, stage: RoleCardStage.open);
      await _shot(tester, '07-word-card');
    });

    _iphone('08-imposter-card', (tester) async {
      await roleCard(tester, index: 2, stage: RoleCardStage.open);
      await _shot(tester, '08-imposter-card');
    });

    _iphone('09-talk-one-phone', (tester) async {
      await _oneRoundPhone(tester, GamePhase.hints);
      await _shot(tester, '09-talk-one-phone');
    });

    _iphone('10-vote-one-phone', (tester) async {
      await _oneRoundPhone(tester, GamePhase.voting);
      await _shot(tester, '10-vote-one-phone');
    });

    _iphone('11-join-room', (tester) async {
      await _joinRoom(tester);
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump(const Duration(milliseconds: 300));
      await _shot(tester, '11-join-room');
    });

    _iphone('12-waiting-room', (tester) async {
      await waitingRoomScreen(tester);
      await _shot(tester, '12-waiting-room', wait: const Duration(seconds: 1));
    });

    _iphone('13-hints-chat', (tester) async {
      await hintsScreen(tester);
      await _shot(tester, '13-hints-chat');
    });

    _iphone('14-vote-online', (tester) async {
      await voteScreen(tester);
      await _shot(tester, '14-vote-online');
    });

    _iphone('15-round-result', (tester) async {
      await resultScreen(tester);
      await _shot(tester, '15-round-result');
    });

    _iphone('16-podium', (tester) async {
      await podiumScreen(tester);
      await _shot(tester, '16-podium', wait: const Duration(seconds: 2));
    });

    _iphone('17-arena', (tester) async {
      final cups = CupsCubit(
        repository: FakeCupsRepository()
          ..myCups.answer = Right(
            MyCups(
              running: [
                _cup(_lang == 'ar' ? 'كأس الجمعة' : 'Friday Cup', done: false),
              ],
              finished: [
                _cup(_lang == 'ar' ? 'كأس الصيف' : 'Summer Cup', done: true),
              ],
            ),
          ),
        analytics: RecordingAnalytics(),
      );
      addTearDown(cups.close);
      final challenges = FakeChallengesCubit(
        initial: ChallengesState(data: sampleChallenges()),
      );
      addTearDown(challenges.close);
      await galleryTab(
        tester,
        shotsLight,
        AppRoutes.arena,
        const ArenaView(),
        cups: cups,
        challenges: challenges,
        me: _me,
      );
      await _shot(tester, '17-arena');
    });

    _iphone('18-friends', (tester) async {
      final friends = FakeFriendsCubit(
        initial: FriendsState(overview: _overview()),
      );
      addTearDown(friends.close);
      await galleryTab(
        tester,
        shotsLight,
        AppRoutes.friends,
        const FriendsView(),
        friends: friends,
        me: _me,
      );
      await _shot(tester, '18-friends');
    });

    _iphone('19-me', (tester) async {
      final friends = FakeFriendsCubit(
        initial: FriendsState(overview: _overview()),
      );
      addTearDown(friends.close);
      await galleryTab(
        tester,
        shotsLight,
        AppRoutes.profile,
        ProfileView(
          storeService: FakeStoreService(availableSnapshot()),
          trialService: FakeAvatarTrialService(),
          analytics: RecordingAnalytics(),
        ),
        friends: friends,
        me: _me,
        summary: _summary,
      );
      await _shot(tester, '19-me');
    });

    _iphone('20-badges', (tester) async {
      final stats = PlayerStatsCubit(
        repository: FakeStatsRepository(const Right(_stats)),
        seenBadgesStore: FakeSeenBadgesStore(),
      );
      addTearDown(stats.close);
      await galleryPage(
        tester,
        shotsLight,
        BlocProvider.value(
          value: stats..load(),
          child: StatsView(
            isGuest: false,
            startAtBadges: true,
            player: StatsPlayer(
              name: shotNames[0],
              id: 'u0',
              avatarId: shotFaces[0],
            ),
          ),
        ),
      );
      await _shot(tester, '20-badges');
    });

    _iphone('21-season-road', (tester) async {
      await pumpSeasonPage(
        tester,
        shotsLight,
        seasonSnapshot(),
        RoadView(
          userId: 'u0',
          name: shotNames[0],
          avatarId: shotFaces[0],
          onOpenSeason: () {},
        ),
        // Motion allowed: the cat of the drawing, not the still avatar.
        still: false,
      );
      await _shot(tester, '21-season-road');
    });
  });
}
