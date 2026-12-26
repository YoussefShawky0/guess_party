import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/services/game_feedback.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/challenges/domain/entities/weekly_challenges.dart';
import 'package:guess_party/features/challenges/domain/repositories/challenges_repository.dart';
import 'package:guess_party/features/challenges/presentation/challenge_text.dart';
import 'package:guess_party/features/challenges/presentation/cubit/challenges_cubit.dart';
import 'package:guess_party/features/cups/domain/entities/cup_summary.dart';
import 'package:guess_party/features/cups/domain/repositories/cups_repository.dart';
import 'package:guess_party/features/cups/presentation/cubit/cups_cubit.dart';
import 'package:guess_party/features/friends/domain/entities/friend_room_invite.dart';
import 'package:guess_party/features/friends/presentation/cubit/friend_invites_cubit.dart';
import 'package:guess_party/features/home/presentation/views/widgets/home_now/home_now_card.dart';
import 'package:guess_party/l10n/app_localizations.dart';

import '../../../../../helpers/game_ui_helpers.dart';
import '../../../../friends/views/friends_view_fakes.dart';
import 'home_now_test.dart' as rule;

class _UnusedCupsRepository implements CupsRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('Repository must not be used');
}

class _UnusedChallengesRepository implements ChallengesRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('Repository must not be used');
}

class _FakeCupsCubit extends CupsCubit {
  _FakeCupsCubit(CupsState initial)
    : super(repository: _UnusedCupsRepository()) {
    emit(initial);
  }
}

class _FakeChallengesCubit extends ChallengesCubit {
  _FakeChallengesCubit(ChallengesState initial)
    : super(repository: _UnusedChallengesRepository()) {
    emit(initial);
  }
}

/// A cubit that refuses to decline: the invite stays in its state.
class _RefusingInvitesCubit extends FakeFriendInvitesCubit {
  _RefusingInvitesCubit({super.invites});

  @override
  Future<void> decline(FriendRoomInvite invite) async {
    throw StateError('declined too late');
  }
}

class _Unrelated extends Cubit<int> {
  _Unrelated() : super(0);
}

AppLocalizations _l10n(Locale locale) => lookupAppLocalizations(locale);

FriendRoomInvite _invite([String name = 'Sara']) => FriendRoomInvite(
  id: 'i1',
  roomId: 'room-1',
  inviter: person('u-inviter', name),
  expiresIn: const Duration(minutes: 20),
);

CupsState _cups([CupSummary? cup, AppErrorCode? loadError]) =>
    CupsState(data: rule.cups([?cup]), loadError: loadError);

ChallengesState _challenges([
  WeeklyChallenge? challenge,
  AppErrorCode? loadError,
]) => ChallengesState(data: rule.week([?challenge]), loadError: loadError);

final _closeChallenge = rule.challenge(ChallengeKey.playRounds, 4, 5);

class _Taps {
  int arena = 0;
  final cups = <String>[];
  final joined = <String>[];
}

Future<_Taps> _pump(
  WidgetTester tester, {
  FakeFriendInvitesCubit? invites,
  CupsCubit? cups,
  ChallengesCubit? challenges,
  Locale locale = const Locale('en'),
  double textScale = 1,
  bool light = false,
  bool reduceMotion = false,
  Size size = const Size(320, 640),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  for (final cubit in <BlocBase<Object?>?>[invites, cups, challenges]) {
    if (cubit != null) addTearDown(cubit.close);
  }

  final unrelated = _Unrelated();
  addTearDown(unrelated.close);
  final taps = _Taps();
  await tester.pumpWidget(
    RepositoryProvider<GameFeedback>.value(
      value: SilentGameFeedback(),
      child: MaterialApp(
        theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: reduceMotion,
          ),
          child: child!,
        ),
        home: Scaffold(
          body: MultiBlocProvider(
            providers: [
              // MultiBlocProvider needs one; the card must not care about it.
              BlocProvider<_Unrelated>.value(value: unrelated),
              if (invites != null)
                BlocProvider<FriendInvitesCubit>.value(value: invites),
              if (cups != null) BlocProvider.value(value: cups),
              if (challenges != null) BlocProvider.value(value: challenges),
            ],
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: HomeNowCard(
                onOpenArena: () => taps.arena++,
                onOpenCup: taps.cups.add,
                onJoined: taps.joined.add,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
  return taps;
}

const _card = Key('home-friend-invite-card');
const _cupCard = Key('home-now-cup');
const _challengeCard = Key('home-now-challenge');

void main() {
  setUpAll(loadGameFonts);

  group('the three kinds at 320 wide, text scale 1.3', () {
    for (final locale in const [Locale('en'), Locale('ar')]) {
      for (final light in [false, true]) {
        final mode = '${locale.languageCode} ${light ? 'light' : 'dark'}';

        testWidgets('invite, $mode', (tester) async {
          final l10n = _l10n(locale);
          await _pump(
            tester,
            invites: FakeFriendInvitesCubit(
              invites: [_invite('A very long inviter name that wraps twice')],
            ),
            locale: locale,
            light: light,
            textScale: 1.3,
          );

          expect(tester.takeException(), isNull);
          expect(find.byKey(_card), findsOneWidget);
          expect(find.text(l10n.homeInviteBody), findsOneWidget);
          expect(find.text(l10n.homeInviteEnter), findsOneWidget);
          expect(find.text(l10n.friendInviteNotNow), findsNothing);
        });

        testWidgets('cup, $mode', (tester) async {
          final l10n = _l10n(locale);
          await _pump(
            tester,
            cups: _FakeCupsCubit(_cups(rule.cup('c1', place: 3))),
            locale: locale,
            light: light,
            textScale: 1.3,
          );

          expect(tester.takeException(), isNull);
          expect(find.byKey(_cupCard), findsOneWidget);
          expect(find.text(l10n.homeCupLastDay('Cup c1')), findsOneWidget);
          expect(find.text(l10n.homeCupPlace(3)), findsOneWidget);
        });

        testWidgets('challenge, $mode', (tester) async {
          final l10n = _l10n(locale);
          await _pump(
            tester,
            challenges: _FakeChallengesCubit(_challenges(_closeChallenge)),
            locale: locale,
            light: light,
            textScale: 1.3,
          );

          expect(tester.takeException(), isNull);
          expect(find.byKey(_challengeCard), findsOneWidget);
          expect(find.text(l10n.challengeLeftRounds(1)), findsOneWidget);
          expect(find.byKey(const Key('home-now-progress')), findsOneWidget);
        });
      }
    }
  });

  group('cup', () {
    testWidgets('under 24 hours says last day, and first place says so', (
      tester,
    ) async {
      final l10n = _l10n(const Locale('en'));
      final taps = await _pump(
        tester,
        cups: _FakeCupsCubit(
          _cups(
            rule.cup(
              'c1',
              endsIn: const Duration(hours: 23, minutes: 59),
              place: 1,
            ),
          ),
        ),
      );

      expect(find.text(l10n.homeCupLastDay('Cup c1')), findsOneWidget);
      expect(find.text(l10n.homeCupFirst), findsOneWidget);

      await tester.tap(find.byKey(_cupCard));
      expect(taps.cups, ['c1']);
    });

    testWidgets('24 hours exactly says soon, and shows my place', (
      tester,
    ) async {
      final l10n = _l10n(const Locale('en'));
      await _pump(
        tester,
        cups: _FakeCupsCubit(
          _cups(rule.cup('c1', endsIn: const Duration(hours: 24), place: 4)),
        ),
      );

      expect(find.text(l10n.homeCupSoon('Cup c1')), findsOneWidget);
      expect(find.text(l10n.homeCupPlace(4)), findsOneWidget);
    });

    testWidgets('a very long cup name stops at two lines', (tester) async {
      final longName = 'The extremely long name of a cup ' * 4;
      await _pump(
        tester,
        cups: _FakeCupsCubit(
          _cups(
            CupSummary(
              id: 'c1',
              name: longName,
              endsIn: const Duration(hours: 3),
              members: 3,
              games: 2,
              place: 2,
              champion: false,
            ),
          ),
        ),
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
      final title = tester.widget<Text>(
        find.textContaining('The extremely long name'),
      );
      expect(title.maxLines, 2);
      expect(title.overflow, TextOverflow.ellipsis);
    });
  });

  group('challenge', () {
    testWidgets('says what is left, the goal and the time, and opens arena', (
      tester,
    ) async {
      final l10n = _l10n(const Locale('en'));
      final taps = await _pump(
        tester,
        challenges: _FakeChallengesCubit(_challenges(_closeChallenge)),
      );

      final time = timeLeftText(
        l10n,
        TimeLeft.of(const Duration(days: 2, hours: 3)),
      );
      expect(find.text(l10n.challengeLeftRounds(1)), findsOneWidget);
      // The slim strip shows the bar instead of the time line; a screen reader
      // still hears the time in the label.
      expect(
        find.text(l10n.homeChallengeGoal('\u2068$time\u2069')),
        findsNothing,
      );
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.descendant(
                of: find.byKey(const Key('home-now-progress')),
                matching: find.byType(LinearProgressIndicator),
              ),
            )
            .value,
        closeTo(.8, 1e-9),
      );

      await tester.tap(find.byKey(_challengeCard));
      expect(taps.arena, 1);
    });

    test('every key has its own text, and friends games count as games', () {
      final l10n = _l10n(const Locale('en'));
      final texts = {
        for (final key in ChallengeKey.values) challengeLeftText(l10n, key, 2),
      };
      // Seven texts for eight keys: games with a friend shares "games".
      expect(texts.length, ChallengeKey.values.length - 1);
      expect(
        challengeLeftText(l10n, ChallengeKey.gamesWithFriend, 2),
        l10n.challengeLeftGames(2),
      );
    });
  });

  group('what is missing', () {
    testWidgets('no provider at all is an empty box', (tester) async {
      await _pump(tester);

      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(HomeNowCard)).height, 0);
    });

    testWidgets('a failed load of cups hides the cup', (tester) async {
      await _pump(
        tester,
        cups: _FakeCupsCubit(_cups(rule.cup('c1'), AppErrorCode.network)),
      );

      expect(find.byKey(_cupCard), findsNothing);
    });

    testWidgets('a failed load of challenges hides the challenge', (
      tester,
    ) async {
      await _pump(
        tester,
        challenges: _FakeChallengesCubit(
          _challenges(_closeChallenge, AppErrorCode.network),
        ),
      );

      expect(find.byKey(_challengeCard), findsNothing);
    });

    testWidgets('a failed cups load does not hide a usable challenge', (
      tester,
    ) async {
      await _pump(
        tester,
        cups: _FakeCupsCubit(_cups(rule.cup('c1'), AppErrorCode.network)),
        challenges: _FakeChallengesCubit(_challenges(_closeChallenge)),
      );

      expect(find.byKey(_challengeCard), findsOneWidget);
    });
  });

  group('invite', () {
    testWidgets('joining goes to the room', (tester) async {
      final cubit = FakeFriendInvitesCubit(invites: [_invite()]);
      final taps = await _pump(tester, invites: cubit);

      await tester.tap(find.byKey(const Key('friend-invite-join')));
      await tester.pump();

      expect(cubit.accepted, ['i1']);
      expect(taps.joined, ['room-1']);
    });

    testWidgets('a failure shows the message and stays on the card', (
      tester,
    ) async {
      final cubit = FakeFriendInvitesCubit(invites: [_invite()])
        ..acceptResult = const Left(
          ServerFailure('x', code: AppErrorCode.network),
        );
      final taps = await _pump(tester, invites: cubit);

      await tester.tap(find.byKey(const Key('friend-invite-join')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(taps.joined, isEmpty);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.byKey(_card), findsOneWidget);
    });

    testWidgets('a double tap joins once', (tester) async {
      final gate = Completer<void>();
      final cubit = FakeFriendInvitesCubit(invites: [_invite()])
        ..acceptGate = gate;
      final taps = await _pump(tester, invites: cubit);

      final join = find.byKey(const Key('friend-invite-join'));
      await tester.tap(join);
      await tester.tap(join);
      await tester.pump();
      gate.complete();
      await tester.pump();

      expect(cubit.accepted, ['i1']);
      expect(taps.joined, ['room-1']);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('an invite that leaves the screen while joining still opens '
        'the room', (tester) async {
      final gate = Completer<void>();
      final cubit = FakeFriendInvitesCubit(invites: [_invite()])
        ..acceptGate = gate;
      final taps = await _pump(tester, invites: cubit, reduceMotion: true);

      await tester.tap(find.byKey(const Key('friend-invite-join')));
      await tester.pump();
      // The live update that drops the accepted invite wins the race.
      await cubit.decline(_invite());
      await tester.pump();
      expect(find.byKey(_card), findsNothing);

      gate.complete();
      await tester.pump();
      expect(taps.joined, ['room-1']);
    });

    testWidgets('while joining the card stays the invite and shows a spinner', (
      tester,
    ) async {
      final gate = Completer<void>();
      final cubit = FakeFriendInvitesCubit(invites: [_invite()])
        ..acceptGate = gate;
      await _pump(
        tester,
        invites: cubit,
        cups: _FakeCupsCubit(_cups(rule.cup('c1'))),
      );

      await tester.tap(find.byKey(const Key('friend-invite-join')));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byKey(_card), findsOneWidget);
      expect(find.byKey(_cupCard), findsNothing);

      gate.complete();
      await tester.pump();
    });

    for (final reduceMotion in [false, true]) {
      for (final dx in [-500.0, 500.0]) {
        testWidgets(
          'swiping the invite away ($dx, reduced motion $reduceMotion) '
          'declines it and the card goes',
          (tester) async {
            final cubit = FakeFriendInvitesCubit(invites: [_invite()]);
            await _pump(tester, invites: cubit, reduceMotion: reduceMotion);

            await tester.drag(find.byKey(_card), Offset(dx, 0));
            await tester.pumpAndSettle();

            expect(cubit.declined, ['i1']);
            expect(find.byKey(_card), findsNothing);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }

    testWidgets('a refused decline still removes the dismissed card', (
      tester,
    ) async {
      final cubit = _RefusingInvitesCubit(invites: [_invite()]);
      await _pump(
        tester,
        invites: cubit,
        cups: _FakeCupsCubit(_cups(rule.cup('c1'))),
      );

      await tester.drag(find.byKey(_card), const Offset(-500, 0));
      await tester.pumpAndSettle();

      // The cubit kept the invite, but the swiped card must not come back
      // and a dismissed Dismissible must not stay in the tree.
      expect(find.byKey(_card), findsNothing);
      expect(find.byType(Dismissible), findsNothing);
      expect(find.byKey(_cupCard), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a screen reader can decline with a custom action', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final l10n = _l10n(const Locale('en'));
      final cubit = FakeFriendInvitesCubit(invites: [_invite()]);
      await _pump(tester, invites: cubit);

      final node = tester.getSemantics(find.text(l10n.homeInviteBody));
      final action = CustomSemanticsAction(label: l10n.friendInviteNotNow);
      expect(
        node.getSemanticsData().customSemanticsActionIds,
        contains(CustomSemanticsAction.getIdentifier(action)),
      );
      tester.semantics.performAction(
        find.semantics.byAction(SemanticsAction.customAction),
        SemanticsAction.customAction,
        args: CustomSemanticsAction.getIdentifier(action),
      );
      await tester.pumpAndSettle();

      expect(cubit.declined, ['i1']);
      expect(find.byKey(_card), findsNothing);
      handle.dispose();
    });

    testWidgets('while joining the card cannot be swiped away', (tester) async {
      final gate = Completer<void>();
      final cubit = FakeFriendInvitesCubit(invites: [_invite()])
        ..acceptGate = gate;
      await _pump(tester, invites: cubit);

      await tester.tap(find.byKey(const Key('friend-invite-join')));
      await tester.pump();
      await tester.drag(find.byKey(_card), const Offset(-500, 0));
      await tester.pump(const Duration(seconds: 1));

      expect(cubit.declined, isEmpty);
      expect(find.byKey(_card), findsOneWidget);

      gate.complete();
      await tester.pump();
    });

    testWidgets('an invite that arrives replaces a challenge', (tester) async {
      final cubit = FakeFriendInvitesCubit();
      await _pump(
        tester,
        invites: cubit,
        challenges: _FakeChallengesCubit(_challenges(_closeChallenge)),
      );
      expect(find.byKey(_challengeCard), findsOneWidget);

      cubit.emit(FriendInvitesState(invites: [_invite()]));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(seconds: 1));

      expect(find.byKey(_card), findsOneWidget);
      expect(find.byKey(_challengeCard), findsNothing);
    });

    testWidgets('a long name takes two lines at most', (tester) async {
      await _pump(
        tester,
        invites: FakeFriendInvitesCubit(
          invites: [_invite('Abdelrahman ' * 12)],
        ),
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
      final title = tester.widget<Text>(find.textContaining('Abdelrahman'));
      expect(title.maxLines, 2);
      expect(title.overflow, TextOverflow.ellipsis);
    });

    testWidgets('the card is not a button, its two buttons are', (
      tester,
    ) async {
      final cubit = FakeFriendInvitesCubit(invites: [_invite()]);
      await _pump(tester, invites: cubit);

      await tester.tap(find.text(_l10n(const Locale('en')).homeInviteBody));
      expect(cubit.accepted, isEmpty);
      expect(cubit.declined, isEmpty);
    });
  });

  group('motion', () {
    testWidgets('a new card fades in over 200 ms', (tester) async {
      final cubit = FakeFriendInvitesCubit();
      await _pump(tester, invites: cubit);

      cubit.emit(FriendInvitesState(invites: [_invite()]));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(FadeTransition), findsWidgets);
      expect(find.byType(SizeTransition), findsWidgets);

      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.getSize(find.byKey(_card)).height, greaterThan(60));
    });

    testWidgets('with reduced motion there is no transition at all', (
      tester,
    ) async {
      await _pump(
        tester,
        challenges: _FakeChallengesCubit(_challenges(_closeChallenge)),
        reduceMotion: true,
      );

      expect(find.byType(AnimatedSwitcher), findsNothing);
      expect(find.byType(SizeTransition), findsNothing);
      expect(find.byKey(_challengeCard), findsOneWidget);
    });
  });

  group('semantics and targets', () {
    testWidgets('a cup card is one button with one label', (tester) async {
      final handle = tester.ensureSemantics();
      final l10n = _l10n(const Locale('en'));
      await _pump(
        tester,
        cups: _FakeCupsCubit(
          _cups(rule.cup('c1', endsIn: const Duration(hours: 5), place: 1)),
        ),
      );

      final semantics = tester.getSemantics(find.byKey(_cupCard));
      expect(
        semantics.label,
        '${l10n.homeCupLastDay('Cup c1')}. ${l10n.homeCupFirst}',
      );
      expect(semantics.flagsCollection.isButton, true);
      expect(
        tester.getSize(find.byKey(_cupCard)).height,
        greaterThanOrEqualTo(44),
      );
      handle.dispose();
    });

    testWidgets('a challenge card says how far along it is', (tester) async {
      final handle = tester.ensureSemantics();
      final l10n = _l10n(const Locale('en'));
      await _pump(
        tester,
        challenges: _FakeChallengesCubit(_challenges(_closeChallenge)),
      );

      final semantics = tester.getSemantics(find.byKey(_challengeCard));
      expect(semantics.label, contains(l10n.challengeProgressOf(4, 5)));
      expect(
        semantics.label,
        contains(challengeTitle(l10n, ChallengeKey.playRounds, 5)),
      );
      handle.dispose();
    });

    testWidgets('the Enter pill is at least 44 px and named', (tester) async {
      final handle = tester.ensureSemantics();
      final l10n = _l10n(const Locale('en'));
      await _pump(
        tester,
        invites: FakeFriendInvitesCubit(invites: [_invite()]),
        textScale: 1.3,
      );

      final size = tester.getSize(find.byKey(const Key('friend-invite-join')));
      expect(size.height, greaterThanOrEqualTo(44));
      expect(size.width, greaterThanOrEqualTo(44));
      expect(find.bySemanticsLabel(l10n.homeInviteEnter), findsOneWidget);
      expect(find.byKey(const Key('friend-invite-not-now')), findsNothing);
      handle.dispose();
    });

    testWidgets('the pill keeps its width while joining', (tester) async {
      final gate = Completer<void>();
      final cubit = FakeFriendInvitesCubit(invites: [_invite()])
        ..acceptGate = gate;
      await _pump(tester, invites: cubit);
      final before = tester.getSize(
        find.byKey(const Key('friend-invite-join')),
      );

      await tester.tap(find.byKey(const Key('friend-invite-join')));
      await tester.pump();

      expect(
        tester.getSize(find.byKey(const Key('friend-invite-join'))),
        before,
      );
      gate.complete();
      await tester.pump();
    });
  });
}
