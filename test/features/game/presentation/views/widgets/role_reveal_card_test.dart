import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/entities/character.dart';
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

Future<(Size, Border)> _pumpCard(
  WidgetTester tester, {
  required bool isImposter,
  bool isScratched = false,
}) async {
  await tester.pumpWidget(
    gameTestApp(
      home: Scaffold(
        body: Center(
          child: RoleRevealCard(
            key: const Key('card'),
            player: _player,
            isImposter: isImposter,
            character: _character,
            isTablet: false,
            isScratched: isScratched,
          ),
        ),
      ),
    ),
  );
  // The scratch cover is what the player sees, so measure that.
  final size = tester.getSize(find.byKey(const Key('scratch-cover')));
  final container = tester.widget<Container>(
    find
        .descendant(
          of: find.byKey(const Key('card')),
          matching: find.byType(Container),
        )
        .first,
  );
  final border = (container.decoration! as BoxDecoration).border! as Border;
  return (size, border);
}

void main() {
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

    expect(imposterSize.width, playerSize.width);
    expect(imposterBorder.top.color, playerBorder.top.color);
  });

  testWidgets('the secret sits in the middle of the card in Arabic', (
    tester,
  ) async {
    await tester.pumpWidget(
      gameTestApp(
        locale: const Locale('ar'),
        home: const Scaffold(
          body: Center(
            child: RoleRevealCard(
              key: Key('card'),
              player: _player,
              isImposter: false,
              character: _character,
              isTablet: false,
            ),
          ),
        ),
      ),
    );

    final cover = tester.getCenter(find.byKey(const Key('scratch-cover')));
    // The row holding the character name, which is centred as a whole.
    final name = tester.getCenter(
      find
          .ancestor(of: find.text(_character.name), matching: find.byType(Row))
          .first,
    );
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
}
