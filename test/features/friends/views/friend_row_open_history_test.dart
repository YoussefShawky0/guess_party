import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:guess_party/features/friends/presentation/views/friends_view.dart';

import 'package:guess_party/features/home/presentation/cubit/home_cubit.dart';
import 'package:guess_party/features/stats/presentation/cubit/badge_summary_cubit.dart';

import '../../../helpers/game_ui_helpers.dart';
import '../../../helpers/home_shell_harness.dart';
import '../../../helpers/stats_fakes.dart';
import 'friends_view_fakes.dart';

Future<FakeFriendsCubit> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = FakeFriendsCubit(
    initial: FriendsState(overview: sampleOverview()),
  );

  final router = testHomeShell(
    initialLocation: AppRoutes.friends,
    home: HomeCubit(repository: FakeHomeRepository(fullUser)),
    badges: BadgeSummaryCubit(
      repository: FakeStatsRepository(statsFailure),
      store: FakeBadgeSummaryStore(),
      userId: fullUser.id,
    ),
    ownsCubits: true,
    friends: cubit,
    tabs: {AppRoutes.friends: const FriendsView()},
    pages: [
      GoRoute(
        path: AppRoutes.friendHistoryTemplate,
        builder: (_, state) => Scaffold(body: Text('page:${state.uri.path}')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(routerApp(router));
  await tester.pump();
  return cubit;
}

void main() {
  setUpAll(loadGameFonts);

  testWidgets('tapping a friend opens the history and reloads on return', (
    tester,
  ) async {
    final cubit = await _pump(tester);
    expect(cubit.loads, 1);

    await tester.tap(find.text('Layla'));
    await tester.pumpAndSettle();
    expect(find.text('page:/friends/f1/history'), findsOneWidget);
    expect(cubit.loads, 1);

    // Back by any route (here the router) refreshes the list.
    final context = tester.element(find.text('page:/friends/f1/history'));
    Navigator.of(context).pop();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('friend-row-f1')), findsOneWidget);
    expect(cubit.loads, 2);
  });

  testWidgets('the menu still works and does not open the history', (
    tester,
  ) async {
    final cubit = await _pump(tester);

    await tester.tap(find.byKey(const Key('friend-menu-f1')));
    await tester.pumpAndSettle();
    expect(find.text('Remove friend'), findsOneWidget);
    expect(find.text('Block'), findsOneWidget);
    expect(find.text('page:/friends/f1/history'), findsNothing);

    await tester.tap(find.text('Remove friend'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('friends-confirm-ok')));
    await tester.pumpAndSettle();
    expect(cubit.calls, ['remove:f1']);
    expect(find.text('page:/friends/f1/history'), findsNothing);
  });

  testWidgets('only friends open a history', (tester) async {
    await _pump(tester);

    await tester.tap(find.text('Hana')); // a sent request
    await tester.pumpAndSettle();
    expect(find.text('page:/friends/o1/history'), findsNothing);
    expect(find.byKey(const Key('sent-row-o1')), findsOneWidget);
  });

  testWidgets('the row is announced as a button and the menu keeps its own', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(tester);

    final open = find.bySemanticsLabel('Open your history with Layla');
    expect(open, findsOneWidget);
    final node = tester.getSemantics(open);
    expect(node.flagsCollection.isButton, isTrue);
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);

    // The menu is its own node: not merged into the row button.
    final menu = tester.getSemantics(
      find.descendant(
        of: find.byKey(const Key('friend-row-f1')),
        matching: find.byIcon(Icons.more_vert),
      ),
    );
    final menuData = menu.getSemanticsData();
    expect(
      '${menuData.label}|${menuData.tooltip}',
      contains('Options for Layla'),
    );
    expect(menuData.hasAction(SemanticsAction.tap), isTrue);
    expect(menu.id, isNot(node.id));
    handle.dispose();
  });
}
