import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/room/data/datasources/room_remote_data_source.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';

void main() {
  group('AvatarCatalog', () {
    test('has 24 ids a01..a24 and an asset for each', () {
      expect(AvatarCatalog.freeIds, hasLength(24));
      expect(AvatarCatalog.freeIds.first, 'a01');
      expect(AvatarCatalog.freeIds.last, 'a24');
      expect(AvatarCatalog.assetFor('a07'), 'assets/avatars/a07.png');
    });

    test('isValid accepts catalog ids only', () {
      expect(AvatarCatalog.isValid('a01'), isTrue);
      expect(AvatarCatalog.isValid('a24'), isTrue);
      expect(AvatarCatalog.isValid('a48'), isTrue);
      expect(AvatarCatalog.isValid('a49'), isFalse);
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
