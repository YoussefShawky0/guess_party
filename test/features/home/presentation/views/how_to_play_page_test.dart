import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/game/presentation/round/round_rules.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/how_to_play_dialog.dart';

import '../../../../helpers/game_ui_helpers.dart';

void main() {
  setUpAll(loadGameFonts);

  testWidgets(
    'opens a full page on the root navigator and returns to the caller',
    (tester) async {
      final nested = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        gameTestApp(
          home: Navigator(
            key: nested,
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => showHowToPlayDialog(context: context),
                  child: const Text('Open tutorial'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open tutorial'));
      await tester.pumpAndSettle();

      final heading = find.text('How to Play');
      expect(heading, findsOneWidget);
      expect(
        ModalRoute.of(tester.element(heading)),
        isA<MaterialPageRoute<void>>(),
      );
      expect(nested.currentState!.canPop(), isFalse);
      expect(
        find.text(
          'A correct vote gets $correctVotePoints points. '
          'If the imposter escapes, they get $imposterEscapePoints.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Let’s play'));
      await tester.pumpAndSettle();
      expect(find.text('Open tutorial'), findsOneWidget);
    },
  );
}
