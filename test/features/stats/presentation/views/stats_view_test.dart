import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/stats/domain/badges.dart';
import 'package:guess_party/features/stats/domain/entities/player_stats.dart';
import 'package:guess_party/features/stats/presentation/cubit/player_stats_cubit.dart';
import 'package:guess_party/features/stats/presentation/views/stats_player.dart';
import 'package:guess_party/features/stats/presentation/views/stats_view.dart';
import 'package:guess_party/features/rewards/presentation/cubit/rewards_cubit.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../helpers/rewards_fakes.dart';
import '../../../../helpers/stats_fakes.dart';

const _veteranish = PlayerStats(
  gamesPlayed: 12,
  gamesWon: 4,
  roundsPlayed: 40,
  roundsAsImposter: 9,
  imposterEscapes: 3,
  correctVotes: 15,
);

Future<(PlayerStatsCubit, FakeStatsRepository)> _pump(
  WidgetTester tester, {
  required FakeStatsRepository repo,
  bool isGuest = false,
  bool startAtBadges = false,
  StatsPlayer? player,
  RewardsCubit? rewards,
}) async {
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = PlayerStatsCubit(
    repository: repo,
    seenBadgesStore: FakeSeenBadgesStore(),
  );
  addTearDown(cubit.close);
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, __) => BlocProvider.value(
          value: cubit..load(),
          child: StatsView(
            isGuest: isGuest,
            startAtBadges: startAtBadges,
            player: player,
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.accountUpgrade,
        builder: (_, __) => const Scaffold(body: Text('Upgrade page')),
      ),
    ],
  );
  addTearDown(router.dispose);
  final app = MaterialApp.router(
    routerConfig: router,
    theme: AppTheme.darkTheme,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('en'),
  );
  await tester.pumpWidget(
    rewards == null ? app : BlocProvider.value(value: rewards, child: app),
  );
  await tester.pumpAndSettle();
  return (cubit, repo);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets('the stage wears the frame the account has chosen', (
    tester,
  ) async {
    final rewards = await loadedRewards(
      FakeRewardsRepository.answering(
        rewardsSnapshot(frame: FrameId.moon, moon: true),
      ),
    );
    await _pump(
      tester,
      repo: FakeStatsRepository(const Right(_veteranish)),
      player: const StatsPlayer(name: 'Shawky', id: 'u1', avatarId: 'a07'),
      rewards: rewards,
    );
    final face = tester.widget<PlayerAvatar>(
      find.ancestor(
        of: find.byType(Image).first,
        matching: find.byType(PlayerAvatar),
      ),
    );
    expect(face.name, 'Shawky');
    expect(face.frameId, FrameId.moon);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(rewards.close);
  });

  testWidgets('without rewards the stage is as it was', (tester) async {
    await _pump(
      tester,
      repo: FakeStatsRepository(const Right(_veteranish)),
      player: const StatsPlayer(name: 'Shawky', id: 'u1', avatarId: 'a07'),
    );
    final face = tester.widget<PlayerAvatar>(
      find.ancestor(
        of: find.byType(Image).first,
        matching: find.byType(PlayerAvatar),
      ),
    );
    expect(face.frameId, FrameId.plain);
  });

  testWidgets('shows the numbers, the stage line and the medals', (
    tester,
  ) async {
    await _pump(
      tester,
      repo: FakeStatsRepository(const Right(_veteranish)),
      player: const StatsPlayer(name: 'Shawky', id: 'u1'),
    );

    expect(find.text('My Stats'), findsOneWidget);
    expect(find.text('Shawky'), findsOneWidget);
    expect(find.text('Played 12 games and 40 rounds'), findsOneWidget);
    // Wins, impostor spotted, escapes.
    expect(find.text('4'), findsOneWidget);
    expect(find.text('15'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Imposter spotted'), findsOneWidget);

    expect(find.text('Badges'), findsOneWidget);
    expect(find.text('2 of 6'), findsOneWidget);
    expect(find.text('First Game'), findsOneWidget);
    expect(find.text('Yours'), findsNWidgets(2));
    expect(find.text('3 of 5'), findsOneWidget);
    expect(find.text('12 of 50'), findsOneWidget);
    expect(find.text('15 of 20'), findsOneWidget);
    expect(find.text('4 of 10'), findsOneWidget);
    expect(find.byKey(const Key('stats-guest-card')), findsNothing);
  });

  testWidgets('without a player the stage keeps only title and line', (
    tester,
  ) async {
    await _pump(tester, repo: FakeStatsRepository(const Right(_veteranish)));

    expect(find.text('My Stats'), findsOneWidget);
    expect(find.text('Played 12 games and 40 rounds'), findsOneWidget);
  });

  testWidgets('a badge opens a sheet with what it is for', (tester) async {
    await _pump(tester, repo: FakeStatsRepository(const Right(_veteranish)));

    expect(
      tester.getSemantics(find.byKey(const Key('badge-detective'))).label,
      contains('Vote for the imposter correctly 20 times'),
    );
    await tester.tap(find.byKey(const Key('badge-detective')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('badge-sheet')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('badge-sheet')),
        matching: find.text('Vote for the imposter correctly 20 times'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('says wins come from Online games, under the numbers', (
    tester,
  ) async {
    await _pump(tester, repo: FakeStatsRepository(const Right(_veteranish)));

    final note = find.text(
      'Wins, escapes and spotted imposters count from Online games only',
    );
    expect(note, findsOneWidget);
    expect(
      tester.getTopLeft(note).dy,
      greaterThan(tester.getBottomLeft(find.text('Escapes')).dy),
    );
  });

  testWidgets('an earned badge below its target looks unlocked', (
    tester,
  ) async {
    await _pump(
      tester,
      repo: FakeStatsRepository(
        const Right(
          PlayerStats(
            gamesPlayed: 12,
            gamesWon: 4,
            roundsPlayed: 40,
            roundsAsImposter: 9,
            imposterEscapes: 3,
            correctVotes: 15,
            earnedBadges: {BadgeId.champion},
          ),
        ),
      ),
    );

    expect(find.text('3 of 6'), findsOneWidget);
    expect(find.text('Yours'), findsNWidgets(3));
    expect(find.text('4 of 10'), findsNothing);
    expect(
      tester.getSemantics(find.byKey(const Key('badge-champion'))).label,
      contains('Unlocked'),
    );
    await tester.tap(find.byKey(const Key('badge-champion')));
    await tester.pumpAndSettle();
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('the sheet says Online only for three badges, not the rest', (
    tester,
  ) async {
    await _pump(tester, repo: FakeStatsRepository(const Right(_veteranish)));

    for (final id in BadgeId.values) {
      await tester.tap(find.byKey(Key('badge-${id.name}')));
      await tester.pumpAndSettle();
      expect(
        find.text('Counts Online games only'),
        id.isOnlineOnly ? findsOneWidget : findsNothing,
        reason: id.name,
      );
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('startAtBadges scrolls the badges into view', (tester) async {
    tester.view.physicalSize = const Size(360, 400);
    await _pump(
      tester,
      repo: FakeStatsRepository(const Right(_veteranish)),
      startAtBadges: true,
    );
    tester.view.physicalSize = const Size(360, 400);
    await tester.pumpAndSettle();

    final top = tester.getTopLeft(find.byKey(const Key('badge-firstGame'))).dy;
    expect(top, lessThan(400));
  });
  testWidgets('guest card opens the account upgrade page', (tester) async {
    await _pump(
      tester,
      repo: FakeStatsRepository(const Right(_veteranish)),
      isGuest: true,
    );

    expect(find.text('So you never lose these numbers'), findsOneWidget);
    await tester.tap(find.byKey(const Key('stats-guest-upgrade')));
    await tester.pumpAndSettle();
    expect(find.text('Upgrade page'), findsOneWidget);
  });

  testWidgets('error shows retry and retry reloads', (tester) async {
    final repo = FakeStatsRepository(statsFailure);
    await _pump(tester, repo: repo);

    expect(find.text('Retry'), findsOneWidget);
    expect(repo.calls, 1);

    repo.result = const Right(_veteranish);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(repo.calls, 2);
    expect(find.text('Imposter spotted'), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
  });

  testWidgets('pull to refresh reloads the stats', (tester) async {
    final repo = FakeStatsRepository(const Right(_veteranish));
    await _pump(tester, repo: repo);
    expect(repo.calls, 1);

    await tester.drag(find.byType(ListView), const Offset(0, 1500));
    await tester.pumpAndSettle();

    expect(repo.calls, 2);
  });
}
