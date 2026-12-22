import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/config/app_config.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/features/challenges/domain/entities/weekly_challenges.dart';
import 'package:guess_party/features/challenges/presentation/cubit/challenges_cubit.dart';
import 'package:guess_party/features/home/presentation/cubit/home_cubit.dart';
import 'package:guess_party/features/home/presentation/views/home_view.dart';
import 'package:guess_party/features/stats/presentation/cubit/badge_summary_cubit.dart';
import 'package:guess_party/shared/design/game_button.dart';

import '../../../helpers/game_ui_helpers.dart';
import '../../../helpers/stats_fakes.dart';
import '../../friends/views/friends_view_fakes.dart';
import '../challenges_test_data.dart';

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

const _row = Key('home-challenges-row');

ChallengesState _data({Map<String, Object?> overrides = const {}}) =>
    ChallengesState(data: sampleChallenges(overrides: overrides));

/// Home with the challenges cubit that is given. Providing none must leave
/// Home exactly as it was before challenges existed.
Future<void> _pumpHome(
  WidgetTester tester, {
  ChallengesCubit? challenges,
  Locale locale = const Locale('en'),
  double textScale = 1,
  Size size = const Size(800, 1600),
  List<String>? layoutErrors,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  if (layoutErrors != null) {
    final previous = FlutterError.onError;
    // `toString` carries the "relevant error-causing widget" with its file;
    // the exception text alone does not.
    FlutterError.onError = (details) => layoutErrors.add(details.toString());
    addTearDown(() => FlutterError.onError = previous);
  }

  final store = FakeBadgeSummaryStore();
  final homeCubit = HomeCubit(repository: FakeHomeRepository(fullUser));
  final summaryCubit = BadgeSummaryCubit(
    repository: FakeStatsRepository(statsFailure),
    store: store,
    userId: fullUser.id,
  );
  addTearDown(homeCubit.close);
  addTearDown(summaryCubit.close);
  final friends = FakeFriendsCubit();
  addTearDown(friends.close);
  if (challenges != null) addTearDown(challenges.close);

  final router = testRouter(
    home: MultiBlocProvider(
      providers: [
        BlocProvider.value(value: homeCubit..loadUserInfo()),
        BlocProvider.value(value: summaryCubit..load()),
        // Home always has the friends cubit, and its top bar depends on it.
        BlocProvider.value(value: friends),
        if (challenges != null) BlocProvider.value(value: challenges),
      ],
      child: HomeView(config: _config, bannerStore: store),
    ),
    pages: [AppRoutes.challenges, AppRoutes.createRoom, AppRoutes.joinRoom],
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

void main() {
  setUpAll(loadGameFonts);

  testWidgets('shows this week, how many are done and the time left', (
    tester,
  ) async {
    await _pumpHome(tester, challenges: FakeChallengesCubit(initial: _data()));

    expect(find.byKey(_row), findsOneWidget);
    expect(find.text('Weekly challenges'), findsOneWidget);
    expect(find.text('1 of 3 done · \u20683 days left\u2069'), findsOneWidget);
    // Not a button of the main set.
    expect(find.byType(GameButton), findsNWidgets(2));
  });

  testWidgets('counts a challenge this app does not know', (tester) async {
    final cubit = FakeChallengesCubit(
      initial: _data(
        overrides: {
          'earned_count': 2,
          'ends_in_seconds': 7200,
          'challenges': [
            challengeJson('play_rounds', progress: 1),
            challengeJson('some_future_key', progress: 3, earned: true),
            challengeJson('different_players', target: 3),
          ],
        },
      ),
    );
    await _pumpHome(tester, challenges: cubit);

    expect(find.text('2 of 3 done · \u20682 hours left\u2069'), findsOneWidget);
  });

  testWidgets('without the cubit Home has no row and looks the same', (
    tester,
  ) async {
    await _pumpHome(tester);

    expect(find.byKey(_row), findsNothing);
    expect(find.byType(GameButton), findsNWidgets(2));
    expect(find.text('Create Room'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('no data yet and failures show nothing', (tester) async {
    final cubit = FakeChallengesCubit();
    await _pumpHome(tester, challenges: cubit);
    expect(find.byKey(_row), findsNothing);

    cubit.setState(const ChallengesState(isLoading: true));
    await tester.pump();
    expect(find.byKey(_row), findsNothing);

    cubit.setState(const ChallengesState(loadError: AppErrorCode.network));
    await tester.pump();
    expect(find.byKey(_row), findsNothing);

    // Old data does not stay up once the refresh failed.
    cubit.setState(
      ChallengesState(
        data: sampleChallenges(),
        loadError: AppErrorCode.network,
      ),
    );
    await tester.pump();
    expect(find.byKey(_row), findsNothing);

    cubit.setState(_data());
    await tester.pump();
    expect(find.byKey(_row), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a cubit that throws leaves Home looking the same', (
    tester,
  ) async {
    await _pumpHome(tester, challenges: ThrowingChallengesCubit());

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _settle(tester);

    expect(tester.takeException(), isNull);
    expect(find.byKey(_row), findsNothing);
    expect(find.byType(GameButton), findsNWidgets(2));
  });

  testWidgets('tapping opens the screen and reloads when coming back', (
    tester,
  ) async {
    final cubit = FakeChallengesCubit(initial: _data());
    await _pumpHome(tester, challenges: cubit);
    expect(cubit.loads, 0);

    await tester.tap(find.byKey(_row));
    await _settle(tester);
    expect(find.text('page:${AppRoutes.challenges}'), findsOneWidget);

    final context = tester.element(find.text('page:${AppRoutes.challenges}'));
    Navigator.of(context).pop();
    await _settle(tester);

    expect(find.byKey(_row), findsOneWidget);
    expect(cubit.loads, 1);
  });

  testWidgets('coming back to the app reloads', (tester) async {
    final cubit = FakeChallengesCubit(initial: _data());
    await _pumpHome(tester, challenges: cubit);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _settle(tester);

    expect(cubit.loads, 1);
  });

  testWidgets('arriving late it never moves a button', (tester) async {
    final cubit = FakeChallengesCubit();
    await _pumpHome(tester, challenges: cubit, size: const Size(360, 780));
    final create = tester.getRect(find.text('Create Room'));
    final join = tester.getRect(find.text('Join Room'));

    cubit.setState(_data());
    await tester.pump();

    expect(tester.getRect(find.text('Create Room')), create);
    expect(tester.getRect(find.text('Join Room')), join);
    expect(
      tester.getRect(find.byKey(_row)).bottom,
      lessThanOrEqualTo(create.top),
    );
  });

  testWidgets('does not reload under another screen', (tester) async {
    final cubit = FakeChallengesCubit(initial: _data());
    await _pumpHome(tester, challenges: cubit);
    await tester.tap(find.byKey(_row));
    await _settle(tester);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _settle(tester);

    expect(cubit.loads, 0);
  });

  testWidgets('says what was earned when Home hears about it first', (
    tester,
  ) async {
    final cubit = FakeChallengesCubit(initial: _data());
    await _pumpHome(tester, challenges: cubit);
    expect(find.text('Challenge complete!'), findsNothing);

    cubit.setState(
      ChallengesState(
        data: sampleChallenges(),
        announcement: const ChallengeAnnouncement(
          id: 1,
          keys: [ChallengeKey.spotImpostor],
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Challenge complete!'), findsOneWidget);

    // The same announcement in a later state is not said again.
    ScaffoldMessenger.of(
      tester.element(find.byKey(_row)),
    ).removeCurrentSnackBar();
    await tester.pump();
    expect(find.text('Challenge complete!'), findsNothing);
    cubit.setState(
      ChallengesState(
        data: sampleChallenges(overrides: {'streak': 5}),
        announcement: const ChallengeAnnouncement(
          id: 1,
          keys: [ChallengeKey.spotImpostor],
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Challenge complete!'), findsNothing);
  });

  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets('the row fits 320 px at 1.3 text in ${locale.languageCode}', (
      tester,
    ) async {
      // The Home hero overflows by itself at this size (also without the
      // row), so that is the only error tolerated: anything else fails.
      final errors = <String>[];
      await _pumpHome(
        tester,
        challenges: FakeChallengesCubit(initial: _data()),
        locale: locale,
        textScale: 1.3,
        size: const Size(320, 700),
        layoutErrors: errors,
      );

      expect(find.byKey(_row), findsOneWidget);
      final rect = tester.getRect(find.byKey(_row));
      expect(rect.left, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(320));
      expect(
        errors.where((e) => !e.contains('home_hero.dart')),
        isEmpty,
        reason: errors.join('\n---\n'),
      );
    });
  }

  testWidgets('Arabic row is a sentence with words between the numbers', (
    tester,
  ) async {
    await _pumpHome(
      tester,
      challenges: FakeChallengesCubit(initial: _data()),
      locale: const Locale('ar'),
    );

    expect(find.text('تحديات الأسبوع'), findsOneWidget);
    expect(find.text('خلّصت 1 من 3 · \u2068فاضل 3 أيام\u2069'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
