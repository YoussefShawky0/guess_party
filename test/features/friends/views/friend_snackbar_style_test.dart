import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:guess_party/features/friends/presentation/views/friends_view.dart';

import '../../../helpers/game_ui_helpers.dart';
import 'friends_view_fakes.dart';

void main() {
  setUpAll(loadGameFonts);

  Future<FakeFriendsCubit> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final cubit = FakeFriendsCubit(
      initial: FriendsState(overview: sampleOverview()),
    );
    addTearDown(cubit.close);
    final router = testRouter(
      home: BlocProvider<FriendsCubit>.value(
        value: cubit,
        child: const FriendsView(),
      ),
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(routerApp(router));
    await tester.pump();
    return cubit;
  }

  void expectDarkSnackBar(WidgetTester tester, String text) {
    final bar = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(find.text(text), findsOneWidget);
    // Not the default light bar: the app's dark surface, floating.
    expect(bar.backgroundColor, AppColors.surface);
    expect(bar.behavior, SnackBarBehavior.floating);
  }

  testWidgets('"Code copied" uses the dark snackbar', (tester) async {
    final copied = <String?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String?);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await pump(tester);

    await tester.tap(find.byKey(const Key('friend-code-copy')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(copied, ['ABCD-2345']);
    expectDarkSnackBar(tester, 'Code copied');
  });

  testWidgets('"Request sent" uses the dark snackbar', (tester) async {
    await pump(tester);

    await tester.enterText(
      find.byKey(const Key('add-by-code-field')),
      'ABCD2345',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('add-by-code-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expectDarkSnackBar(tester, 'Request sent');
  });
}
