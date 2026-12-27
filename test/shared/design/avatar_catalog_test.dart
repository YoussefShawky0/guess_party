import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/features/room/data/datasources/room_remote_data_source.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

void main() {
  group('AvatarCatalog', () {
    test('has 24 ids a01..a24 and an asset for each', () {
      expect(AvatarCatalog.freeIds, hasLength(24));
      expect(AvatarCatalog.freeIds.first, 'a01');
      expect(AvatarCatalog.freeIds.last, 'a24');
      expect(AvatarCatalog.assetFor('a07'), 'assets/avatars/a07.png');
    });

    test('has 53 ids a01..a53: free, packs, rewards, then seasons', () {
      expect(AvatarCatalog.allIds, hasLength(53));
      expect(AvatarCatalog.allIds.toSet(), hasLength(53));
      expect(AvatarCatalog.allIds.first, 'a01');
      expect(AvatarCatalog.allIds.last, 'a53');
      expect(AvatarCatalog.rewardIds, ['a49']);
      expect(AvatarCatalog.disguiseIds, hasLength(12));
      expect(AvatarCatalog.disguiseIds.first, 'a25');
      expect(AvatarCatalog.disguiseIds.last, 'a36');
      expect(AvatarCatalog.animalIds, hasLength(12));
      expect(AvatarCatalog.animalIds.first, 'a37');
      expect(AvatarCatalog.animalIds.last, 'a48');
      expect(AvatarCatalog.allIds, [
        ...AvatarCatalog.freeIds,
        ...AvatarCatalog.disguiseIds,
        ...AvatarCatalog.animalIds,
        ...AvatarCatalog.rewardIds,
        ...AvatarCatalog.seasonIds,
      ]);
      expect(AvatarCatalog.seasonIds, ['a50', 'a51', 'a52', 'a53']);
    });

    test('a season avatar is never free, never in a pack, never usable', () {
      for (final id in AvatarCatalog.seasonIds) {
        expect(AvatarCatalog.isValid(id), isTrue);
        expect(AvatarCatalog.isSeason(id), isTrue);
        expect(AvatarCatalog.isFree(id), isFalse);
        expect(AvatarCatalog.disguiseIds, isNot(contains(id)));
        expect(AvatarCatalog.animalIds, isNot(contains(id)));
        expect(StoreSnapshot.productForAvatar(id), isNull);
        expect(
          StoreSnapshot(owned: StoreProduct.values.toSet()).canUseAvatar(id),
          isFalse,
        );
        for (var i = 0; i < 500; i++) {
          expect(AvatarCatalog.defaultFor('seed-$i'), isNot(id));
        }
      }
      expect(AvatarCatalog.isSeason('a49'), isFalse);
      expect(AvatarCatalog.isSeason(null), isFalse);
    });

    test('a reward avatar is shown but is nobody\'s to pick for now', () {
      const id = 'a49';
      expect(AvatarCatalog.isValid(id), isTrue);
      expect(AvatarCatalog.isFree(id), isFalse);
      expect(AvatarCatalog.disguiseIds, isNot(contains(id)));
      expect(AvatarCatalog.animalIds, isNot(contains(id)));
      expect(StoreSnapshot.productForAvatar(id), isNull);
      expect(const StoreSnapshot().canUseAvatar(id), isFalse);
      expect(
        StoreSnapshot(owned: StoreProduct.values.toSet()).canUseAvatar(id),
        isFalse,
      );
      expect(
        PlayerAvatar.backgroundFor(name: 'Sam', avatarId: id),
        AvatarCatalog.backgroundOf(id),
      );
      for (var i = 0; i < 500; i++) {
        expect(AvatarCatalog.defaultFor('seed-$i'), isNot(id));
      }
    });

    test('every id has its picture in assets/avatars', () {
      for (final id in AvatarCatalog.allIds) {
        expect(
          File(AvatarCatalog.assetFor(id)).existsSync(),
          isTrue,
          reason: AvatarCatalog.assetFor(id),
        );
      }
    });

    test('the three groups do not overlap and isFree tells them apart', () {
      final free = AvatarCatalog.freeIds.toSet();
      final disguises = AvatarCatalog.disguiseIds.toSet();
      final animals = AvatarCatalog.animalIds.toSet();
      expect(free.intersection(disguises), isEmpty);
      expect(free.intersection(animals), isEmpty);
      expect(disguises.intersection(animals), isEmpty);
      expect(AvatarCatalog.isFree('a01'), isTrue);
      expect(AvatarCatalog.isFree('a24'), isTrue);
      expect(AvatarCatalog.isFree('a25'), isFalse);
      expect(AvatarCatalog.isFree('a36'), isFalse);
      expect(AvatarCatalog.isFree('a37'), isFalse);
      expect(AvatarCatalog.isFree('a48'), isFalse);
      expect(AvatarCatalog.isFree('a49'), isFalse);
      expect(AvatarCatalog.isFree(''), isFalse);
    });

    test('free defaults did not change for known seeds', () {
      // Worked out by hand with the logic of the 24-avatar catalog:
      // ids[stableHash(seed) % 24]. Everyone who never chose keeps this face.
      const expected = {
        'user-1': 'a24',
        'u': 'a22',
        'x': 'a01',
        'abc': 'a19',
        'u1': 'a05',
        'omar': 'a24',
      };
      expected.forEach((seed, id) {
        expect(AvatarCatalog.defaultFor(seed), id, reason: seed);
      });
    });

    test('defaults never leave the free 24, for any seed', () {
      for (var i = 0; i < 1000; i++) {
        final seed = 'seed-$i';
        final old =
            'a${(PlayerAvatar.stableHash(seed) % 24 + 1).toString().padLeft(2, '0')}';
        expect(AvatarCatalog.defaultFor(seed), old, reason: seed);
        expect(AvatarCatalog.isFree(AvatarCatalog.defaultFor(seed)), isTrue);
      }
    });
    test('isValid accepts catalog ids only', () {
      expect(AvatarCatalog.isValid('a01'), isTrue);
      expect(AvatarCatalog.isValid('a24'), isTrue);
      expect(AvatarCatalog.isValid('a48'), isTrue);
      expect(AvatarCatalog.isValid('a49'), isTrue);
      expect(AvatarCatalog.isValid('a53'), isTrue);
      expect(AvatarCatalog.isValid('a54'), isFalse);
      expect(AvatarCatalog.isValid('a00'), isFalse);
      expect(AvatarCatalog.isValid('../a01'), isFalse);
      expect(AvatarCatalog.isValid(''), isFalse);
      expect(AvatarCatalog.isValid(null), isFalse);
    });

    test('defaultFor is stable and always a free id', () {
      expect(
        AvatarCatalog.defaultFor('user-1'),
        AvatarCatalog.defaultFor('user-1'),
      );
      for (final seed in ['', 'x', 'عمر', 'a-very-long-seed' * 10]) {
        expect(AvatarCatalog.isFree(AvatarCatalog.defaultFor(seed)), isTrue);
      }
      final spread = {
        for (var i = 0; i < 200; i++) AvatarCatalog.defaultFor('user-$i'),
      };
      expect(spread.length, greaterThan(10));
      expect(spread.every(AvatarCatalog.isFree), isTrue);
    });

    test('resolve keeps a valid id and falls back to the default', () {
      expect(AvatarCatalog.resolve('a09', seed: 'u'), 'a09');
      expect(
        AvatarCatalog.resolve(null, seed: 'u'),
        AvatarCatalog.defaultFor('u'),
      );
      expect(
        AvatarCatalog.resolve('nope', seed: 'u'),
        AvatarCatalog.defaultFor('u'),
      );
    });
  });

  group('avatarForRequest (sent when creating or joining a room)', () {
    test('a valid picked avatar wins', () {
      expect(
        RoomRemoteDataSourceImpl.avatarForRequest(
          'a03',
          userId: 'u',
          metadata: {'avatar_id': 'a10'},
        ),
        'a03',
      );
    });

    test('otherwise the profile avatar, then the stable default', () {
      expect(
        RoomRemoteDataSourceImpl.avatarForRequest(
          null,
          userId: 'u',
          metadata: {'avatar_id': 'a10'},
        ),
        'a10',
      );
      expect(
        RoomRemoteDataSourceImpl.avatarForRequest(
          null,
          userId: 'u',
          metadata: {'avatar_id': 'bogus'},
        ),
        AvatarCatalog.defaultFor('u'),
      );
      expect(
        RoomRemoteDataSourceImpl.avatarForRequest(
          null,
          userId: 'u',
          metadata: null,
        ),
        AvatarCatalog.defaultFor('u'),
      );
    });

    test('signed-out sends nothing', () {
      expect(
        RoomRemoteDataSourceImpl.avatarForRequest(
          null,
          userId: null,
          metadata: null,
        ),
        isNull,
      );
    });
  });
}
