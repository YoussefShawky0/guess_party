import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/widgets/error_screen.dart';

import '../../helpers/game_ui_helpers.dart';

void main() {
  setUpAll(loadGameFonts);

  for (final locale in [const Locale('en'), const Locale('ar')]) {
    testWidgets('fits 320x640 at text scale 1.3 in $locale', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var retries = 0;
      var backs = 0;
      await tester.pumpWidget(
        gameTestApp(
          locale: locale,
          textScale: 1.3,
          home: ErrorScreen(
            message: 'Could not load. ' * 6,
            onRetry: () => retries++,
            onGoBack: () => backs++,
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.byType(TextButton));
      expect(backs, 1);
      expect(retries, 0);
    });
  }

  testWidgets('without retry, go back is the main button', (tester) async {
    var backs = 0;
    await tester.pumpWidget(
      gameTestApp(
        home: ErrorScreen(message: 'Nope', onGoBack: () => backs++),
      ),
    );
    expect(find.byType(TextButton), findsNothing);
    await tester.tap(find.text('Go Back'));
    expect(backs, 1);
  });
}
