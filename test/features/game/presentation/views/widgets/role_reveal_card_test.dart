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

const _drawnCharacter = Character(
  id: '38ce6106-f06f-4cc9-83da-b83435b80601',
  name: 'محمد صلاح',
  emoji: '⚽',
  category: 'football_players',
  difficulty: 'easy',
  isActive: true,
);

Finder _findWordImage() => find.byWidgetPredicate(
  (widget) =>
      widget is Image &&
      widget.image is AssetImage &&
      (widget.image as AssetImage).assetName ==
          'assets/words/${_drawnCharacter.id}.png',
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
  Character character = _character,
}) async {
  await tester.pumpWidget(
    _app(
      RoleRevealCard(
        player: _player,
        isImposter: isImposter,
        character: character,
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

  testWidgets('a drawn word shows its picture and name', (tester) async {
    await _pumpCard(
      tester,
      isImposter: false,
      isScratched: true,
      character: _drawnCharacter,
    );

    expect(_findWordImage(), findsOneWidget);
    expect(find.text(_drawnCharacter.name), findsOneWidget);
    expect(find.text(_drawnCharacter.emoji), findsNothing);
  });

  testWidgets('the imposter card hides the drawn word', (tester) async {
    await _pumpCard(
      tester,
      isImposter: true,
      isScratched: true,
      character: _drawnCharacter,
    );

    expect(_findWordImage(), findsNothing);
    expect(find.text(_drawnCharacter.name), findsNothing);
    expect(find.text(_drawnCharacter.emoji), findsNothing);
  });

  testWidgets('the imposter card hides the category picture for a new word', (
    tester,
  ) async {
    const character = Character(
      id: 'new-word',
      name: 'New football player',
      emoji: '⚽',
      category: 'football_players',
      difficulty: 'easy',
      isActive: true,
    );
    await _pumpCard(
      tester,
      isImposter: true,
      isScratched: true,
      character: character,
    );

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image ==
                const AssetImage('assets/icons/category/football_players.png'),
      ),
      findsNothing,
    );
  });

  testWidgets('a drawn word fits the card at text scale 2 in Arabic', (
    tester,
  ) async {
    const card = RoleRevealCard(
      player: _player,
      isImposter: false,
      character: _drawnCharacter,
      isTablet: false,
    );
    await tester.pumpWidget(
      _app(card, locale: const Locale('ar'), textScale: 2),
    );

    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byWidget(card)), _cardSize);
    final window = tester.getRect(find.byKey(const Key('scratch-cover')));
    for (final finder in [_findWordImage(), find.text(_drawnCharacter.name)]) {
      final bounds = tester.getRect(finder);
      expect(window.contains(bounds.topLeft), isTrue);
      expect(window.contains(bounds.bottomRight), isTrue);
    }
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
