import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/utils/cairo_time.dart';
import 'package:guess_party/features/season/data/models/season_album_model.dart';
import 'package:guess_party/features/season/data/models/season_snapshot_model.dart';
import 'package:guess_party/features/season/domain/entities/season_album.dart';
import 'package:guess_party/features/season/domain/entities/season_snapshot.dart';
import 'package:guess_party/l10n/app_localizations_ar.dart';

import '../../helpers/season_fakes.dart';

Map<String, dynamic> _copy() => {
  ...contractJson,
  'seasons': [
    for (final season in contractJson['seasons'] as List)
      {
        ...season as Map<String, dynamic>,
        'items': [...season['items'] as List],
      },
  ],
};

void main() {
  group('SeasonSnapshotModel', () {
    test('reads the exact example of the contract', () {
      final snapshot = SeasonSnapshotModel.fromJson(contractJson);

      expect(snapshot.serverNow, DateTime.utc(2027, 1, 20, 18));
      expect(snapshot.coins, 166);
      expect(snapshot.roadSeasonId, 'pharaohs');
      expect(snapshot.nameColor, 'gold');
      expect(snapshot.victoryId, isNull);
      expect(snapshot.extras, ['gold']);
      expect(snapshot.delta.coins, 3);
      expect(snapshot.delta.steps, 1);
      expect(snapshot.delta.milestones, isEmpty);

      final season = snapshot.seasons.single;
      expect(season.status, SeasonStatus.current);
      expect(season.steps, 13);
      expect(season.completedAt, isNull);
      expect(season.items.map((it) => it.id), [
        'mummy',
        'hippo',
        'croc',
        'pyramid',
        'cat',
        'royal',
      ]);
      expect(season.item('mummy')!.owned, isTrue);
      expect(season.item('mummy')!.price, 75);
      expect(season.item('cat')!.price, isNull);
      expect(season.item('cat')!.kind, SeasonItemKind.legendary);
      expect(season.daysLeft(snapshot.serverNow), 12);
      expect(snapshot.ownsAvatar('a50'), isTrue);
      expect(snapshot.ownsAvatar('a51'), isFalse);
      expect(snapshot.road, season);
    });

    test('keeps the milestones of a step', () {
      final json = _copy()
        ..['delta'] = {
          'coins': 15,
          'steps': 2,
          'milestones': [
            {'season_id': 'pharaohs', 'step': 7},
          ],
        };
      final delta = SeasonSnapshotModel.fromJson(json).delta;
      expect(delta.milestones.single.step, 7);
      expect(delta.milestones.single.seasonId, 'pharaohs');
    });

    test(
      'skips seasons, items, kinds, statuses and extras it does not know',
      () {
        final json = _copy();
        final seasons = json['seasons'] as List;
        final items = (seasons.first as Map)['items'] as List;
        items
          ..add({
            'id': 'sphinx',
            'kind': 'avatar',
            'look_id': 'a54',
            'price': 10,
            'owned': true,
          })
          ..add({
            'id': 'scarab',
            'kind': 'sticker',
            'look_id': 'x',
            'price': 10,
            'owned': true,
          })
          // A known id with the wrong kind is not the item this build knows.
          ..add({
            'id': 'hippo',
            'kind': 'frame',
            'look_id': 'royal',
            'price': 1,
            'owned': true,
          });
        seasons
          ..add({
            'id': 'ramadan',
            'starts_at': '2027-02-01T22:00:00+00:00',
            'ends_at': '2027-03-01T22:00:00+00:00',
            'status': 'upcoming',
            'steps': 0,
            'completed_at': null,
            'items': [],
          })
          ..add({
            ...seasons.first as Map<String, dynamic>,
            'id': 'pharaohs',
            'status': 'frozen',
          });
        json['extras'] = ['gold', 'rainbow'];
        json['name_color'] = 'rainbow';
        json['victory_id'] = 'confetti';

        final snapshot = SeasonSnapshotModel.fromJson(json);

        expect(snapshot.seasons, hasLength(1));
        expect(snapshot.seasons.single.items, hasLength(6));
        expect(snapshot.extras, ['gold']);
        expect(snapshot.nameColor, isNull);
        expect(snapshot.victoryId, isNull);
      },
    );

    test('an avatar item must point at a season avatar', () {
      final json = _copy();
      final items = ((json['seasons'] as List).first as Map)['items'] as List;
      items[1] = {
        'id': 'hippo',
        'kind': 'avatar',
        'look_id': 'a05',
        'price': 90,
        'owned': true,
      };

      final snapshot = SeasonSnapshotModel.fromJson(json);

      expect(snapshot.seasons.single.item('hippo'), isNull);
      expect(snapshot.ownsAvatar('a05'), isFalse);
    });

    test('an upcoming season has no items and a start day', () {
      final json = _copy();
      final season = (json['seasons'] as List).first as Map<String, dynamic>;
      season
        ..['status'] = 'upcoming'
        ..['items'] = <dynamic>[]
        ..['steps'] = 0;

      final parsed = SeasonSnapshotModel.fromJson(json).seasons.single;

      expect(parsed.items, isEmpty);
      expect(parsed.startDay, DateTime.utc(2027, 1, 1));
    });

    test('a broken answer is an error, not a half snapshot', () {
      final json = _copy()..remove('coins');
      expect(() => SeasonSnapshotModel.fromJson(json), throwsA(anything));
    });
  });

  group('SeasonAlbumModel', () {
    final json = {
      'seasons': [
        {
          'id': 'pharaohs',
          'completed_at': '2027-01-25T10:00:00+00:00',
          'items': [
            {'id': 'mummy', 'kind': 'avatar', 'look_id': 'a50', 'owned': true},
            {'id': 'cat', 'kind': 'legendary', 'look_id': 'a53', 'owned': true},
            {'id': 'comet', 'kind': 'avatar', 'look_id': 'a60', 'owned': true},
          ],
        },
        {
          'id': 'football',
          'completed_at': null,
          'items': [
            {'id': 'ball', 'kind': 'avatar', 'look_id': 'a54', 'owned': true},
          ],
        },
      ],
    };

    test('keeps known seasons and items only, and carries no price', () {
      final album = SeasonAlbumModel.fromJson(json);

      expect(album.seasons.map((it) => it.id), ['pharaohs']);
      final pharaohs = album.seasons.single;
      // A finished road with items missing is not a complete season.
      expect(pharaohs.completedAt, isNotNull);
      expect(pharaohs.isComplete, isFalse);
      expect(pharaohs.items.map((it) => it.id), ['mummy', 'cat']);
      expect(pharaohs.items.every((it) => it.price == null), isTrue);
    });

    test('a season is complete when everything to collect is owned', () {
      final all = SeasonAlbum.of(
        seasonSnapshot(owned: {'mummy', 'hippo', 'croc', 'pyramid', 'cat'}),
      );
      final noCat = SeasonAlbum.of(
        seasonSnapshot(owned: {'mummy', 'hippo', 'croc', 'pyramid'}),
      );

      expect(all.seasons.single.isComplete, isTrue);
      expect(noCat.seasons.single.isComplete, isFalse);
    });

    test('the own album is made of the started seasons of the snapshot', () {
      final started = SeasonAlbum.of(seasonSnapshot());
      final upcoming = SeasonAlbum.of(
        seasonSnapshot(status: SeasonStatus.upcoming, steps: 0),
      );

      expect(started.seasons.single.id, 'pharaohs');
      expect(upcoming.seasons, isEmpty);
    });
  });

  group('Arabic counts', () {
    final ar = AppLocalizationsAr();

    test('steps and days use the right form for every count', () {
      expect(ar.seasonStepsLeft(1), 'فاضلك خطوة على شنطة الكوينز');
      expect(ar.seasonStepsLeft(2), 'فاضلك خطوتين على شنطة الكوينز');
      expect(ar.seasonStepsLeft(5), 'فاضلك 5 خطوات على شنطة الكوينز');
      expect(ar.seasonStepsLeft(17), 'فاضلك 17 خطوة على شنطة الكوينز');
      expect(ar.framesDaysLeft(12), 'فاضل 12 يوم');
      expect(ar.seasonGainBoth(3, 1), 'اتضافلك 3 كوينز وخطوة');
      expect(ar.seasonGainBoth(3, 2), 'اتضافلك 3 كوينز وخطوتين');
      expect(ar.seasonStartsOn(1, '3'), 'بيبدأ 1 مارس');
    });
  });

  group('CairoTime', () {
    test('winter is UTC+2, summer UTC+3 with the switches of Egypt', () {
      // 2027: last Friday of April is the 30th, last Thursday of October the 28th.
      expect(
        CairoTime.offsetAt(DateTime.utc(2027, 4, 29, 21, 59)),
        const Duration(hours: 2),
      );
      expect(
        CairoTime.offsetAt(DateTime.utc(2027, 4, 29, 22)),
        const Duration(hours: 3),
      );
      expect(
        CairoTime.offsetAt(DateTime.utc(2027, 10, 28, 20, 59)),
        const Duration(hours: 3),
      );
      expect(
        CairoTime.offsetAt(DateTime.utc(2027, 10, 28, 21)),
        const Duration(hours: 2),
      );
    });

    test('a Cairo day starts at 22:00Z in winter and 21:00Z in summer', () {
      expect(
        CairoTime.day(DateTime.utc(2027, 1, 20, 21, 59)),
        DateTime.utc(2027, 1, 20),
      );
      expect(
        CairoTime.day(DateTime.utc(2027, 1, 20, 22)),
        DateTime.utc(2027, 1, 21),
      );
      expect(
        CairoTime.day(DateTime.utc(2027, 7, 1, 20, 59)),
        DateTime.utc(2027, 7, 1),
      );
      expect(
        CairoTime.day(DateTime.utc(2027, 7, 1, 21)),
        DateTime.utc(2027, 7, 2),
      );
    });
  });
}
