import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/features/friends/domain/entities/friends_overview.dart';
import 'package:guess_party/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:guess_party/features/friends/presentation/views/friends_view.dart';

import '../../../helpers/game_ui_helpers.dart';
import '../../friends/views/friends_view_fakes.dart';

const _entry = Key('friends-cups-entry');

Future<void> _pump(
  WidgetTester tester,
  FriendsOverview overview, {
  Locale locale = const Locale('en'),
  double textScale = 1,
  Size size = const Size(800, 2400),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = FakeFriendsCubit(initial: FriendsState(overview: overview));
  addTearDown(cubit.close);
  final router = testRouter(
    home: BlocProvider<FriendsCubit>.value(
      value: cubit,
      child: const FriendsView(),
    ),
    pages: [AppRoutes.cups],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    routerApp(router, locale: locale, textScale: textScale),
  );
  await tester.pump();
}

void main() {
  setUpAll(loadGameFonts);

  testWidgets('with no friends at all the row is still there', (tester) async {
    await _pump(tester, const FriendsOverview(myFriendCode: 'ABCD2345'));

    expect(find.byKey(const Key('friends-empty')), findsOneWidget);
    expect(find.byKey(_entry), findsOneWidget);
    expect(find.text('Cups'), findsOneWidget);
    expect(
      find.text('Keep score with your group for two weeks'),
      findsOneWidget,
    );
  });

  testWidgets('it is the first thing on the screen', (tester) async {
    await _pump(tester, sampleOverview());

    final entry = tester.getTopLeft(find.byKey(_entry)).dy;
    for (final key in [
      const Key('friend-code-card'),
      const Key('add-by-code-card'),
      const Key('friend-row-f1'),
    ]) {
      expect(entry < tester.getTopLeft(find.byKey(key)).dy, isTrue);
    }
  });

  testWidgets('tapping it opens the cups', (tester) async {
    await _pump(tester, const FriendsOverview(myFriendCode: 'ABCD2345'));
    await tester.tap(find.byKey(_entry));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('page:${AppRoutes.cups}'), findsOneWidget);
  });

  testWidgets('reads in Arabic', (tester) async {
    await _pump(
      tester,
      const FriendsOverview(myFriendCode: 'ABCD2345'),
      locale: const Locale('ar'),
    );
    expect(find.text('الكاسات'), findsOneWidget);
    expect(find.text('احسبوا النقط مع شلّتكم لمدة أسبوعين'), findsOneWidget);
  });

  for (final locale in [const Locale('en'), const Locale('ar')]) {
    testWidgets(
      'no overflow at 320 px, text scale 1.3, ${locale.languageCode}',
      (tester) async {
        await _pump(
          tester,
          sampleOverview(),
          locale: locale,
          textScale: 1.3,
          size: const Size(320, 2400),
        );
        expect(tester.takeException(), isNull);
        expect(find.byKey(_entry), findsOneWidget);
      },
    );
  }
}
