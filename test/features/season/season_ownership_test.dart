import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/season/domain/entities/season_snapshot.dart';
import 'package:guess_party/features/room/domain/room_setup.dart';
import 'package:guess_party/features/room/presentation/views/widgets/roster_controller.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';

import '../../helpers/season_fakes.dart';

void main() {
  group('who owns a season avatar', () {
    test(
      'the legendary counts as an avatar, a frame or a victory does not',
      () {
        final snapshot = seasonSnapshot(
          owned: {'mummy', 'cat', 'royal', 'pyramid'},
        );

        expect(snapshot.ownsAvatar('a50'), isTrue);
        expect(snapshot.ownsAvatar('a53'), isTrue);
        expect(snapshot.ownsAvatar('a51'), isFalse);
        expect(snapshot.ownsAvatar('royal'), isFalse);
        expect(snapshot.ownedAvatarIds, ['a50', 'a53']);
        expect(snapshot.ownsFrame('royal'), isTrue);
      },
    );

    test('an upcoming season owns nothing', () {
      final snapshot = seasonSnapshot(status: SeasonStatus.upcoming, steps: 0);
      expect(snapshot.ownedAvatarIds, isEmpty);
    });
  });

  group('the Shared-Device table', () {
    test('only the first seat can start with a season avatar', () {
      final roster = RosterController(
        names: ['Ann', 'Bob', 'Cy'],
        avatarIds: ['a50', 'a51', 'a52'],
      );
      addTearDown(roster.dispose);

      expect(roster.rows[0].avatarId, 'a50');
      expect(AvatarCatalog.isFree(roster.rows[1].avatarId), isTrue);
      expect(AvatarCatalog.isFree(roster.rows[2].avatarId), isTrue);
    });

    test('a saved group gives a season avatar to the first seat only', () {
      final roster = RosterController(names: ['', '']);
      addTearDown(roster.dispose);
      roster.fill(
        LocalGroup(
          names: const ['Ann', 'Bob'],
          avatarIds: const ['a50', 'a50'],
        ),
        canUse: AvatarCatalog.isFree,
        canUseOwn: (id) => id == 'a50',
      );

      expect(roster.rows[0].avatarId, 'a50');
      expect(roster.rows[1].avatarId, roster.rows[1].defaultAvatar);
    });

    test('a saved group never brings it back for someone who lost it', () {
      final roster = RosterController(names: ['', '']);
      addTearDown(roster.dispose);
      roster.fill(
        LocalGroup(
          names: const ['Ann', 'Bob'],
          avatarIds: const ['a50', 'a07'],
        ),
        canUse: AvatarCatalog.isFree,
      );

      expect(roster.rows[0].avatarId, roster.rows[0].defaultAvatar);
      expect(roster.rows[1].avatarId, 'a07');
    });
  });
}
