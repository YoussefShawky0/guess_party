import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/entities/character.dart';
import 'package:guess_party/features/game/presentation/views/widgets/local_role_reveal/pass_phone_card.dart';
import 'package:guess_party/features/game/presentation/views/widgets/local_role_reveal/role_reveal_card.dart';

import '../../../../../helpers/game_ui_helpers.dart';

const _player = Player(
  id: 'p1',
  roomId: 'r1',
  userId: 'u1',
  username: 'Sam',
  score: 0,
  isHost: false,
);

const _character = Character(
  id: 'c1',
  name: 'Cat',
  emoji: 'x',
  category: 'animals',
  difficulty: 'easy',
  isActive: true,
);

/// The size the screen gives the card on a phone (5:7).
const _cardSize = Size(300, 420);

Widget _app(
  Widget card, {
  Locale locale = const Locale('en'),
  double textScale = 1,
}) {
  return gameTestApp(
    locale: locale,
    textScale: textScale,
    home: Scaffold(
      body: Center(
        child: SizedBox.fromSize(size: _cardSize, child: card),
      ),
    ),
  );
}

Future<(Size, Border)> _pumpCard(
  WidgetTester tester, {
  required bool isImposter,
  bool isScratched = false,
}) async {
  await tester.pumpWidget(
    _app(
      RoleRevealCard(
        player: _player,
        isImposter: isImposter,
        character: _character,
        isTablet: false,
        isScratched: isScratched,
      ),
    ),
  );
  // The scratch cover is what the player sees, so measure that.
  final size = tester.getSize(find.byKey(const Key('scratch-cover')));
  final face = tester.widget<Container>(
    find.byKey(const Key('reveal-card-face')),
  );
  final border = (face.decoration! as BoxDecoration).border! as Border;
  return (size, border);
}

void main() {
  setUpAll(loadGameFonts);

  testWidgets('before scratching, the imposter card looks like any other', (
    tester,
  ) async {
    final (imposterSize, imposterBorder) = await _pumpCard(
      tester,
      isImposter: true,
    );
    final (playerSize, playerBorder) = await _pumpCard(
      tester,
      isImposter: false,
    );

    expect(imposterSize, playerSize);
    expect(imposterBorder.top.color, playerBorder.top.color);
  });

  testWidgets('the secret sits in the middle of the card in Arabic', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        locale: const Locale('ar'),
        const RoleRevealCard(
          player: _player,
          isImposter: false,
          character: _character,
          isTablet: false,
        ),
      ),
    );

    final cover = tester.getCenter(find.byKey(const Key('scratch-cover')));
    final name = tester.getCenter(find.text(_character.name));
    expect(name.dx, moreOrLessEquals(cover.dx, epsilon: 1));
  });

  testWidgets('after scratching, the border shows the role colour', (
    tester,
  ) async {
    final (_, imposterBorder) = await _pumpCard(
      tester,
      isImposter: true,
      isScratched: true,
    );
    final (_, playerBorder) = await _pumpCard(
      tester,
      isImposter: false,
      isScratched: true,
    );

    expect(imposterBorder.top.color, isNot(playerBorder.top.color));
  });

  testWidgets('both faces fit the card at text scale 2 in Arabic', (
    tester,
  ) async {
    const longName = Player(
      id: 'p2',
      roomId: 'r1',
      userId: 'u2',
      username: 'عبد الرحمن محمد',
      score: 0,
      isHost: false,
    );
    for (final card in [
      const PassPhoneCard(player: longName, isTablet: false),
      const RoleRevealCard(
        player: longName,
        isImposter: true,
        character: _character,
        isTablet: false,
      ),
      const RoleRevealCard(
        player: longName,
        isImposter: false,
        character: _character,
        isTablet: false,
      ),
    ]) {
      await tester.pumpWidget(
        _app(card, locale: const Locale('ar'), textScale: 2),
      );
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byWidget(card)), _cardSize);
    }
  });
}
