import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final criticalLayouts = [
  for (final size in const [Size(320, 640), Size(412, 915)])
    for (final scale in [1.0, 2.0])
      for (final locale in const [Locale('en'), Locale('ar')])
        (size: size, scale: scale, locale: locale),
];

const wideName = 'WWWWWWWWWWWWWWWWWWWW';

Future<void> expectReachableAction(
  WidgetTester tester,
  Finder action,
  Size screen,
) async {
  expect(tester.takeException(), isNull);
  await tester.ensureVisible(action);
  await tester.pump();
  expect(tester.takeException(), isNull);
  final box = tester.getRect(action);
  expect(box.width, greaterThanOrEqualTo(48));
  expect(box.height, greaterThanOrEqualTo(48));
  expect((Offset.zero & screen).contains(box.center), isTrue);
  expect(action.hitTestable(), findsOneWidget);
}
