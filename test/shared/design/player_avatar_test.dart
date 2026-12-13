import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

Widget _wrap(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('shows the illustration for a valid avatar id', (tester) async {
    await tester.pumpWidget(
      _wrap(const PlayerAvatar(name: 'Sam', avatarId: 'a03', size: 48)),
    );

    final image = tester.widget<Image>(find.byType(Image));
    expect((image.image as AssetImage).assetName, 'assets/avatars/a03.png');
    expect(image.fit, BoxFit.cover);
    expect(image.filterQuality, FilterQuality.medium);
    expect(find.byType(ClipOval), findsOneWidget);
    expect(find.text('S'), findsNothing);
  });

  testWidgets('keeps the letter avatar without or with an unknown id', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const PlayerAvatar(name: 'Sam')));
    expect(find.text('S'), findsOneWidget);
    expect(find.byType(Image), findsNothing);

    await tester.pumpWidget(
      _wrap(const PlayerAvatar(name: 'Sam', avatarId: 'zzz')),
    );
    expect(find.text('S'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('the warning dot still shows over an illustration', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const PlayerAvatar(name: 'Sam', avatarId: 'a01', showDot: true)),
    );
    expect(find.byKey(const Key('player-avatar-dot')), findsOneWidget);
  });
}
