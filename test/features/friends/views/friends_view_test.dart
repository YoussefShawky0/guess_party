import '../../../helpers/critical_layout.dart';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/friends/domain/entities/friend_relation.dart';
import 'package:guess_party/features/friends/domain/entities/friends_overview.dart';
import 'package:guess_party/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:guess_party/features/friends/presentation/views/friends_view.dart';

import '../../../helpers/game_ui_helpers.dart';
import 'friends_view_fakes.dart';

Future<void> _pump(
  WidgetTester tester,
  FakeFriendsCubit cubit, {
  bool isGuest = false,
  Locale locale = const Locale('en'),
  double textScale = 1,
  ThemeData? theme,
  Size size = const Size(800, 2400),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  addTearDown(cubit.close);

  final router = testRouter(
    home: BlocProvider<FriendsCubit>.value(
      value: cubit,
      child: FriendsView(isGuest: isGuest),
    ),
    pages: [AppRoutes.accountUpgrade],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    routerApp(router, locale: locale, textScale: textScale, theme: theme),
  );
  await tester.pump();
}

FriendsState _loaded([FriendsOverview? overview]) =>
    FriendsState(overview: overview ?? sampleOverview());

void main() {
  for (final (:size, :scale, :locale) in criticalLayouts) {
    testWidgets('critical layout $size at $scale in ${locale.languageCode}', (
      tester,
    ) async {
      final overview = FriendsOverview(
        myFriendCode: 'ABCD2345',
        friends: [for (var i = 0; i < 10; i++) person('p$i', wideName)],
      );
      await _pump(
        tester,
        FakeFriendsCubit(initial: _loaded(overview)),
        isGuest: true,
        locale: locale,
        textScale: scale,
        size: size,
      );
      await expectReachableAction(
        tester,
        find.byKey(const Key('friends-guest-upgrade')),
        size,
      );
    });
  }

  setUpAll(loadGameFonts);

  testWidgets('shows the sections in order and keeps blocked collapsed', (
    tester,
  ) async {
    await _pump(tester, FakeFriendsCubit(initial: _loaded()));

    double top(Finder f) => tester.getTopLeft(f).dy;
    final order = [
      find.text('Crew'),
      find.byKey(const Key('incoming-row-i1')),
      find.text('Your friends (2)'),
      find.byKey(const Key('friend-row-f1')),
      find.byKey(const Key('add-by-code-card')),
      find.byKey(const Key('friend-code-card')),
      find.byKey(const Key('sent-row-o1')),
      find.byKey(const Key('friends-blocked-section')),
      find.byKey(const Key('friend-code-share')),
    ];
    for (final f in order) {
      expect(f, findsOneWidget);
    }
    final tops = order.map(top).toList();
    expect(tops, orderedEquals([...tops]..sort()));

    expect(find.text('ABCD-2345'), findsOneWidget);
    // Collapsed: the blocked person is not built.
    expect(find.byKey(const Key('blocked-row-b1')), findsNothing);
    await tester.tap(find.byKey(const Key('friends-blocked-section')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('blocked-row-b1')), findsOneWidget);
  });

  testWidgets('incoming requests only show when there are any', (tester) async {
    await _pump(
      tester,
      FakeFriendsCubit(initial: _loaded(sampleOverview(incoming: false))),
    );
    expect(find.byKey(const Key('incoming-row-i1')), findsNothing);
    expect(find.text('Friend requests'), findsNothing);
  });

  testWidgets('empty state says how to get friends', (tester) async {
    await _pump(
      tester,
      FakeFriendsCubit(
        initial: _loaded(const FriendsOverview(myFriendCode: 'ABCD2345')),
      ),
    );
    expect(find.byKey(const Key('friends-empty')), findsOneWidget);
    expect(find.text('No friends yet'), findsOneWidget);
    expect(find.textContaining('add people after a game'), findsOneWidget);
  });

  testWidgets('first load shows a spinner', (tester) async {
    await _pump(
      tester,
      FakeFriendsCubit(initial: const FriendsState(isLoading: true)),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byKey(const Key('friend-code-card')), findsNothing);
  });

  testWidgets('first-load error offers a retry that loads again', (
    tester,
  ) async {
    final cubit = FakeFriendsCubit(
      initial: const FriendsState(loadError: AppErrorCode.network),
    );
    await _pump(tester, cubit);

    expect(find.byKey(const Key('friends-load-error')), findsOneWidget);
    // Plain words, not the error code.
    expect(find.textContaining('network'), findsNothing);

    cubit.stateOnLoad = _loaded();
    await tester.tap(find.byKey(const Key('friends-retry')));
    await tester.pumpAndSettle();

    expect(cubit.loads, 1);
    expect(find.byKey(const Key('friend-code-card')), findsOneWidget);
  });

  testWidgets('a failed refresh keeps the content and shows a snackbar', (
    tester,
  ) async {
    final cubit = FakeFriendsCubit(initial: _loaded());
    cubit.stateOnLoad = FriendsState(
      overview: sampleOverview(),
      loadError: AppErrorCode.network,
    );
    await _pump(tester, cubit);

    await tester.drag(
      find.byKey(const Key('friend-code-card')),
      // The pull must cover a quarter of the (tall) test viewport.
      const Offset(0, 1800),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(cubit.loads, 1);
    expect(find.byKey(const Key('friend-row-f1')), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  group('add by code', () {
    Future<void> type(WidgetTester tester, String text) async {
      await tester.enterText(find.byKey(const Key('add-by-code-field')), text);
      await tester.pump();
    }

    testWidgets('success clears the field and says so', (tester) async {
      final cubit = FakeFriendsCubit(initial: _loaded());
      await _pump(tester, cubit);

      await type(tester, 'wxyz-9876');
      await tester.tap(find.byKey(const Key('add-by-code-button')));
      await tester.pump(const Duration(milliseconds: 400));

      expect(cubit.addedCodes, ['wxyz-9876']);
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('add-by-code-field')))
            .controller!
            .text,
        isEmpty,
      );
      final message = find.text('Request sent');
      final field = find.byKey(const Key('add-by-code-field'));
      expect(message, findsOneWidget);
      expect(
        tester.getTopLeft(message).dy,
        greaterThan(tester.getBottomLeft(field).dy),
      );
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('an accepted outcome says you are friends', (tester) async {
      final cubit = FakeFriendsCubit(initial: _loaded())
        ..addResult = const Right(FriendRequestOutcome.accepted);
      await _pump(tester, cubit);

      await type(tester, 'WXYZ9876');
      await tester.tap(find.byKey(const Key('add-by-code-button')));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('You are now friends'), findsOneWidget);
    });

    testWidgets('failure keeps the text and shows a friendly error', (
      tester,
    ) async {
      final cubit = FakeFriendsCubit(initial: _loaded())
        ..addResult = const Left(
          ServerFailure(
            'FRIEND_CODE_NOT_FOUND',
            code: AppErrorCode.friendCodeNotFound,
          ),
        );
      await _pump(tester, cubit);

      await type(tester, 'NOPE1234');
      await tester.tap(find.byKey(const Key('add-by-code-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(
        tester
            .widget<TextField>(find.byKey(const Key('add-by-code-field')))
            .controller!
            .text,
        'NOPE1234',
      );
      expect(
        find.text('No player has this code. Check it and try again.'),
        findsOneWidget,
      );
      expect(find.textContaining('FRIEND_CODE_NOT_FOUND'), findsNothing);
    });

    testWidgets('the button is off while the field is empty', (tester) async {
      await _pump(tester, FakeFriendsCubit(initial: _loaded()));
      final button = find.byKey(const Key('add-by-code-button'));
      await tester.tap(button);
      await tester.pump();
      expect(find.text('Request sent'), findsNothing);
    });
  });

  testWidgets('removing a friend asks first; cancel does nothing', (
    tester,
  ) async {
    final cubit = FakeFriendsCubit(initial: _loaded());
    await _pump(tester, cubit);

    await tester.tap(find.byKey(const Key('friend-menu-f1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove friend'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Remove Layla?'), findsOneWidget);

    await tester.tap(find.byKey(const Key('friends-confirm-cancel')));
    await tester.pumpAndSettle();
    expect(cubit.calls, isEmpty);

    await tester.tap(find.byKey(const Key('friend-menu-f1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove friend'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('friends-confirm-ok')));
    await tester.pumpAndSettle();
    expect(cubit.calls, ['remove:f1']);
  });

  testWidgets('blocking a friend and an incoming request both ask first', (
    tester,
  ) async {
    final cubit = FakeFriendsCubit(initial: _loaded());
    await _pump(tester, cubit);

    await tester.tap(find.byKey(const Key('friend-menu-f2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Block'));
    await tester.pumpAndSettle();
    expect(find.text('Block Omar?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('friends-confirm-ok')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('friend-menu-i1')));
    await tester.pumpAndSettle();
    // An incoming request has no Remove entry.
    expect(find.text('Remove friend'), findsNothing);
    await tester.tap(find.text('Block'));
    await tester.pumpAndSettle();
    expect(cubit.calls, ['block:f2']);
    await tester.tap(find.byKey(const Key('friends-confirm-ok')));
    await tester.pumpAndSettle();

    expect(cubit.calls, ['block:f2', 'block:i1']);
  });

  testWidgets('accept, decline, cancel and unblock reach the cubit', (
    tester,
  ) async {
    final cubit = FakeFriendsCubit(initial: _loaded());
    await _pump(tester, cubit);

    await tester.tap(find.byKey(const Key('incoming-accept-i1')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('incoming-decline-i1')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('sent-cancel-o1')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('friends-blocked-section')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('blocked-unblock-b1')));
    await tester.pump();

    expect(cubit.calls, [
      'respond:i1:true',
      'respond:i1:false',
      'remove:o1',
      'unblock:b1',
    ]);
  });

  testWidgets('an action failure shows a friendly snackbar', (tester) async {
    final cubit = FakeFriendsCubit(initial: _loaded())
      ..actionResult = AppErrorCode.friendLimitReached;
    await _pump(tester, cubit);

    await tester.tap(find.byKey(const Key('incoming-accept-i1')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      find.text('The friends or requests limit is reached.'),
      findsOneWidget,
    );
  });

  group('guest nudge', () {
    testWidgets('shows for a guest with a friend and opens account upgrade', (
      tester,
    ) async {
      await _pump(tester, FakeFriendsCubit(initial: _loaded()), isGuest: true);

      expect(find.byKey(const Key('friends-guest-nudge')), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const Key('friends-guest-upgrade')),
      );
      await tester.tap(find.byKey(const Key('friends-guest-upgrade')));
      await tester.pumpAndSettle();
      expect(find.text('page:${AppRoutes.accountUpgrade}'), findsOneWidget);
    });

    testWidgets('hidden for a guest without friends', (tester) async {
      await _pump(
        tester,
        FakeFriendsCubit(initial: _loaded(sampleOverview(friends: false))),
        isGuest: true,
      );
      expect(find.byKey(const Key('friends-guest-nudge')), findsNothing);
    });

    testWidgets('hidden for a full account', (tester) async {
      await _pump(tester, FakeFriendsCubit(initial: _loaded()));
      expect(find.byKey(const Key('friends-guest-nudge')), findsNothing);
    });
  });

  testWidgets('Arabic: RTL layout, the code stays left-to-right', (
    tester,
  ) async {
    await _pump(
      tester,
      FakeFriendsCubit(initial: _loaded()),
      locale: const Locale('ar'),
      isGuest: true,
    );

    expect(find.text('الشلة'), findsWidgets);
    expect(find.text('كودك إنت'), findsOneWidget);
    final codeContext = tester.element(
      find.byKey(const Key('friend-code-text')),
    );
    expect(Directionality.of(codeContext), TextDirection.ltr);
    expect(
      Directionality.of(tester.element(find.byType(FriendsView))),
      TextDirection.rtl,
    );
    expect(tester.takeException(), isNull);
  });

  for (final locale in const [Locale('en'), Locale('ar')]) {
    for (final theme in [AppTheme.darkTheme, AppTheme.lightTheme]) {
      testWidgets(
        'Crew fits at 320 × 640, ${locale.languageCode} ${theme.brightness.name}',
        (tester) async {
          final overview = FriendsOverview(
            myFriendCode: 'ABCD2345',
            friends: [
              person('f1', 'A very long friend name that must be cut off'),
            ],
            incoming: [
              person('i1', 'Another extremely long incoming name here'),
            ],
            outgoing: [person('o1', 'Long sent request person name goes here')],
            blocked: [person('b1', 'Long blocked person name goes here too')],
          );
          await _pump(
            tester,
            FakeFriendsCubit(initial: _loaded(overview)),
            isGuest: true,
            textScale: 1.3,
            size: const Size(320, 640),
            locale: locale,
            theme: theme,
          );
          final blocked = find.byKey(const Key('friends-blocked-section'));
          await tester.ensureVisible(blocked);
          await tester.pumpAndSettle();
          await tester.tap(blocked);
          await tester.pumpAndSettle();
          expect(
            find.text('Long blocked person name goes here too'),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
