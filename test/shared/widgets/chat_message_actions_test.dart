import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/shared/widgets/chat_message_actions.dart';

import '../../helpers/game_ui_helpers.dart';

void main() {
  testWidgets('the report reason can be typed and comes back', (tester) async {
    String? reason;
    await tester.pumpWidget(
      gameTestApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => reason = await askChatReportReason(context),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'spam');
    await tester.tap(find.byType(ElevatedButton));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(reason, 'spam');
  });
}
