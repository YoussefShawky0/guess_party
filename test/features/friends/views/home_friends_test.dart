import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/config/app_config.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/features/friends/domain/entities/friend_room_invite.dart';
import 'package:guess_party/features/friends/presentation/cubit/friend_invites_cubit.dart';
import 'package:guess_party/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:guess_party/features/home/presentation/cubit/home_cubit.dart';
import 'package:guess_party/features/home/presentation/views/home_view.dart';
import 'package:guess_party/features/home/presentation/views/widgets/friend_invite_card.dart';
import 'package:guess_party/features/home/presentation/views/widgets/home_top_bar.dart';
import 'package:guess_party/features/stats/domain/badge_summary.dart';
import 'package:guess_party/features/stats/presentation/cubit/badge_summary_cubit.dart';
import 'package:guess_party/shared/design/game_button.dart';

import '../../../helpers/game_ui_helpers.dart';
import '../../../helpers/stats_fakes.dart';
import 'friends_view_fakes.dart';

const _config = AppConfig(
  environment: AppEnvironment.development,
  distribution: AppDistribution.internal,
  supabaseUrl: 'https://example.supabase.co',
  supabasePublishableKey: 'sb_publishable_test',
  sentryDsn: null,
  sentryTracesSampleRate: 0,
  sentryRelease: null,
  sentryDist: null,
);

FriendRoomInvite _invite(String id, String roomId, String name) =>
    FriendRoomInvite(
      id: id,
      roomId: roomId,
      inviter: person('inviter-$id', name),
      expiresIn: const Duration(minutes: 20),
    );

/// Home with the friends cubits that are given. Providing none must leave Home
/// exactly as it was before friends existed.
Future<void> _pumpHome(
  WidgetTester tester, {
  FriendsCubit? friends,
  FriendInvitesCubit? invites,
  Locale locale = const Locale('en'),
  double textScale = 1,
  Size size = const Size(800, 1600),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final store = FakeBadgeSummaryStore();
  final homeCubit = HomeCubit(repository: FakeHomeRepository(fullUser));
  final summaryCubit = BadgeSummaryCubit(
    repository: FakeStatsRepository(statsFailure),
    store: store,
    userId: fullUser.id,
  );
  addTearDown(homeCubit.close);
  addTearDown(summaryCubit.close);
  if (friends != null) addTearDown(friends.close);
  if (invites != null) addTearDown(invites.close);

  final router = testRouter(
    home: MultiBlocProvider(
      providers: [
        BlocProvider.value(value: homeCubit..loadUserInfo()),
        BlocProvider.value(value: summaryCubit..load()),
        if (friends != null) BlocProvider.value(value: friends),
        if (invites != null) BlocProvider.value(value: invites),
      ],
      child: HomeView(config: _config, bannerStore: store),
    ),
    pages: [
      AppRoutes.friends,
      AppRoutes.createRoom,
      AppRoutes.joinRoom,
      AppRoutes.settings,
      AppRoutes.stats,
      '/room/:roomId/waiting',
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    routerApp(router, locale: locale, textScale: textScale),
  );
  await _settle(tester);
}

/// Home has endless animations, so never `pumpAndSettle`.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 3));
  await tester.pump(const Duration(milliseconds: 500));
}

Badge _badge(WidgetTester tester) =>
    tester.widget<Badge>(find.byKey(const Key('home-friends-badge')));

void main() {
  setUpAll(loadGameFonts);

  testWidgets('without friends cubits Home has no entry and no card', (
    tester,
  ) async {
    await _pumpHome(tester);

    expect(find.byKey(const Key('home-friends-button')), findsNothing);
    expect(find.byKey(const Key('home-friend-invite-card')), findsNothing);
    expect(find.byType(GameButton), findsNWidgets(2));
  });

  testWidgets('cubits that fail leave Home looking the same', (tester) async {
    // The stubs of the real cubits throw on every call.
    final friends = FriendsCubit(repository: UnusedFriendsRepository());
    final invites = FriendInvitesCubit(
      repository: UnusedFriendsRepository(),
      userId: 'u1',
    );
    await _pumpHome(tester, friends: friends, invites: invites);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _settle(tester);

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('home-friend-invite-card')), findsNothing);
    expect(_badge(tester).isLabelVisible, isFalse);
    expect(find.byType(GameButton), findsNWidgets(2));
    expect(find.text('Create Room'), findsOneWidget);
  });

  testWidgets('the Friends entry has a badge only when requests wait', (
    tester,
  ) async {
    final friends = FakeFriendsCubit(
      initial: FriendsState(overview: sampleOverview(incoming: false)),
    );
    await _pumpHome(tester, friends: friends);

    expect(find.byKey(const Key('home-friends-button')), findsOneWidget);
    expect(_badge(tester).isLabelVisible, isFalse);

    friends.setState(FriendsState(overview: sampleOverview()));
    await tester.pump();
    expect(_badge(tester).isLabelVisible, isTrue);
    expect(
      find.descendant(
        of: find.byKey(const Key('home-friends-badge')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('opening Friends and coming back reloads the count', (
    tester,
  ) async {
    final friends = FakeFriendsCubit();
    await _pumpHome(tester, friends: friends);
    expect(friends.loads, 0);

    await tester.tap(find.byKey(const Key('home-friends-button')));
    await _settle(tester);
    expect(find.text('page:${AppRoutes.friends}'), findsOneWidget);
    expect(friends.loads, 0);

    final navigator = Navigator.of(
      tester.element(find.text('page:${AppRoutes.friends}')),
    );
    navigator.pop();
    await _settle(tester);

    expect(find.byKey(const Key('home-friends-button')), findsOneWidget);
    expect(friends.loads, 1);
  });

  testWidgets('coming back to the app reloads friends and invites', (
    tester,
  ) async {
    final friends = FakeFriendsCubit();
    final invites = FakeFriendInvitesCubit();
    await _pumpHome(tester, friends: friends, invites: invites);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    expect(friends.loads, 1);
    expect(invites.refreshes, 1);
  });

  group('invite card', () {
    testWidgets('shows the newest invite with Join and Not now', (
      tester,
    ) async {
      final invites = FakeFriendInvitesCubit(
        invites: [
          _invite('new', 'r-new', 'Layla'),
          _invite('old', 'r-old', 'Omar'),
        ],
      );
      await _pumpHome(tester, invites: invites);

      expect(find.byKey(const Key('home-friend-invite-card')), findsOneWidget);
      expect(find.text('Layla invited you to play'), findsOneWidget);
      expect(find.textContaining('Omar'), findsNothing);
      expect(find.text('Join'), findsOneWidget);
      expect(find.text('Not now'), findsOneWidget);
    });

    testWidgets('Join success goes to that waiting room', (tester) async {
      final invites = FakeFriendInvitesCubit(
        invites: [_invite('i1', 'room-42', 'Layla')],
      );
      await _pumpHome(tester, invites: invites);

      await tester.tap(find.byKey(const Key('friend-invite-join')));
      await _settle(tester);

      expect(invites.accepted, ['i1']);
      expect(find.text('page:/room/:roomId/waiting'), findsOneWidget);
      expect(
        GoRouter.of(
          tester.element(find.byType(Scaffold).last),
        ).routerDelegate.currentConfiguration.uri.path,
        AppRoutes.roomWaiting('room-42'),
      );
    });

    testWidgets('Join failure stays on Home with a friendly snackbar', (
      tester,
    ) async {
      final invites =
          FakeFriendInvitesCubit(invites: [_invite('i1', 'room-42', 'Layla')])
            ..acceptResult = const Left(
              ServerFailure('ROOM_FULL', code: AppErrorCode.roomFull),
            );
      await _pumpHome(tester, invites: invites);

      await tester.tap(find.byKey(const Key('friend-invite-join')));
      await _settle(tester);

      expect(find.text('page:/room/:roomId/waiting'), findsNothing);
      expect(find.byKey(const Key('home-friend-invite-card')), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.textContaining('ROOM_FULL'), findsNothing);
    });

    testWidgets('while joining the buttons do not react twice', (tester) async {
      final gate = Completer<void>();
      final invites = FakeFriendInvitesCubit(
        invites: [_invite('i1', 'room-42', 'Layla')],
      )..acceptGate = gate;
      await _pumpHome(tester, invites: invites);

      await tester.tap(find.byKey(const Key('friend-invite-join')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('friend-invite-join')));
      await tester.tap(find.byKey(const Key('friend-invite-not-now')));
      await tester.pump();

      expect(invites.accepted, ['i1']);
      expect(invites.declined, isEmpty);

      gate.complete();
      await _settle(tester);
    });

    testWidgets('Not now hides the card', (tester) async {
      final invites = FakeFriendInvitesCubit(
        invites: [_invite('i1', 'room-42', 'Layla')],
      );
      await _pumpHome(tester, invites: invites);

      await tester.tap(find.byKey(const Key('friend-invite-not-now')));
      await tester.pump();

      expect(invites.declined, ['i1']);
      expect(find.byKey(const Key('home-friend-invite-card')), findsNothing);
    });

    testWidgets('Arabic RTL', (tester) async {
      final invites = FakeFriendInvitesCubit(
        invites: [_invite('i1', 'room-42', 'ليلى')],
      );
      final friends = FakeFriendsCubit(
        initial: FriendsState(overview: sampleOverview()),
      );
      await _pumpHome(
        tester,
        invites: invites,
        friends: friends,
        locale: const Locale('ar'),
      );

      expect(find.text('ليلى عزمك تلعبوا'), findsOneWidget);
      expect(find.text('انضم'), findsOneWidget);
      expect(find.text('مش دلوقتي'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets(
      'invite card and top bar fit 320 px at 1.3 scale (${locale.languageCode})',
      (tester) async {
        // Home itself already overflows by 28 px at this size without any friends
        // cubit, so the new widgets are checked on their own.
        tester.view.physicalSize = const Size(320, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        final router = testRouter(
          home: Scaffold(
            body: Column(
              children: [
                HomeTopBar(
                  userInfo: fullUser,
                  summary: const BadgeSummary(
                    unlocked: 12,
                    total: 24,
                    gamesPlayed: 5,
                  ),
                  onProfile: () {},
                  onTrophy: () {},
                  onSettings: () {},
                  onFriends: () {},
                  pendingFriendRequests: 12,
                ),
                FriendInviteCard(
                  invite: _invite(
                    'i1',
                    'r',
                    'A very long inviter name that wraps',
                  ),
                  isJoining: false,
                  disabled: false,
                  onJoin: () {},
                  onDecline: () {},
                ),
              ],
            ),
          ),
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          routerApp(router, textScale: 1.3, locale: locale),
        );
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('home-friends-button')), findsOneWidget);
      },
    );
  }
}
