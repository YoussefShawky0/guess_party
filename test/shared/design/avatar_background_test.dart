import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

int _channel(double value) => (value * 255).round();

void main() {
  testWidgets('the table colour is the real PNG pixel for all 48 avatars', (
    tester,
  ) async {
    final mismatches = <String>[];
    await tester.runAsync(() async {
      for (final id in AvatarCatalog.allIds) {
        final data = await rootBundle.load(AvatarCatalog.assetFor(id));
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        final image = (await codec.getNextFrame()).image;
        final bytes = (await image.toByteData())!;
        final x = (image.width * 0.5).floor();
        final y = (image.height * 0.03).floor();
        final at = (y * image.width + x) * 4;
        final table = AvatarCatalog.backgroundOf(id);
        final expected = [
          _channel(table.r),
          _channel(table.g),
          _channel(table.b),
        ];
        final actual = [for (var i = 0; i < 3; i++) bytes.getUint8(at + i)];
        for (var i = 0; i < 3; i++) {
          if ((expected[i] - actual[i]).abs() > 2) {
            mismatches.add('$id table $expected pixel $actual');
            break;
          }
        }
        image.dispose();
        codec.dispose();
      }
    });
    expect(mismatches, isEmpty);
  });

  test('backgroundOf refuses an id that is not in the catalog', () {
    expect(() => AvatarCatalog.backgroundOf('a49'), throwsArgumentError);
  });

  test('backgroundFor: the table colour, else the letter colour', () {
    expect(
      PlayerAvatar.backgroundFor(name: 'Omar', avatarId: 'a34'),
      AvatarCatalog.backgroundOf('a34'),
    );
    for (final id in [null, 'nope']) {
      expect(
        PlayerAvatar.backgroundFor(name: 'Omar', avatarId: id),
        PlayerAvatar.colorFor('Omar'),
      );
    }
  });
}
