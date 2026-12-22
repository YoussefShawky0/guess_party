import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/cups/data/models/cup_detail_model.dart';
import 'package:guess_party/features/cups/data/models/my_cups_model.dart';
import 'package:guess_party/features/cups/data/models/room_cup_model.dart';

import '../cups_test_data.dart';

void main() {
  group('get_my_cups', () {
    test('reads the plan example', () {
      final cups = MyCupsModel.fromJson(myCupsJson());

      final cup = cups.running.single;
      expect(cup.id, 'cup-1');
      expect(cup.name, 'Friday');
      expect(cup.endsIn, const Duration(seconds: 90000));
      expect(cup.members, 6);
      expect(cup.games, 3);
      expect(cup.place, 2);
      expect(cup.champion, isFalse);
      expect(cups.finished, isEmpty);
      expect(cups.isEmpty, isFalse);
    });

    test('empty lists are fine', () {
      final cups = MyCupsModel.fromJson(myCupsJson(running: [], finished: []));
      expect(cups.isEmpty, isTrue);
    });

    test('a cup without games has no place', () {
      final cup = MyCupsModel.fromJson(
        myCupsJson(
          running: [
            cupSummaryJson(overrides: {'place': null, 'games': 0}),
          ],
        ),
      ).running.single;
      expect(cup.place, isNull);
      expect(cup.games, 0);
    });

    test('a finished cup keeps the order and its champion mark', () {
      final cups = MyCupsModel.fromJson(
        myCupsJson(
          running: [],
          finished: [
            cupSummaryJson(
              overrides: {
                'id': 'b',
                'ends_in_seconds': 0,
                'champion': true,
                'place': 1,
              },
            ),
            cupSummaryJson(overrides: {'id': 'a', 'ends_in_seconds': 0}),
          ],
        ),
      );
      expect(cups.finished.map((c) => c.id), ['b', 'a']);
      expect(cups.finished.first.champion, isTrue);
      expect(cups.finished.first.endsIn, Duration.zero);
    });

    test('whole numbers that arrive as 3.0 are accepted', () {
      final cup = MyCupsModel.fromJson(
        myCupsJson(
          running: [
            cupSummaryJson(
              overrides: {'members': 6.0, 'games': 3.0, 'place': 2.0},
            ),
          ],
        ),
      ).running.single;
      expect((cup.members, cup.games, cup.place), (6, 3, 2));
    });

    final bad = <String, Object?>{
      'not a map': 'x',
      'null': null,
      'running missing': {'finished': []},
      'finished missing': {'running': []},
      'running is not a list': {'running': 'x', 'finished': []},
      'finished is not a list': {'running': [], 'finished': {}},
    };
    for (final entry in bad.entries) {
      test('rejects ${entry.key}', () {
        expect(() => MyCupsModel.fromJson(entry.value), throwsFormatException);
      });
    }

    final badFields = <String, Map<String, Object?>>{
      'id missing': {'id': null},
      'id empty': {'id': ''},
      'id number': {'id': 4},
      'name missing': {'name': null},
      'name blank': {'name': '   '},
      'name number': {'name': 5},
      'seconds missing': {'ends_in_seconds': null},
      'seconds text': {'ends_in_seconds': '5'},
      'seconds negative': {'ends_in_seconds': -1},
      'seconds fraction': {'ends_in_seconds': 1.5},
      'seconds NaN': {'ends_in_seconds': double.nan},
      'seconds infinite': {'ends_in_seconds': double.infinity},
      'members missing': {'members': null},
      'members negative': {'members': -2},
      'members text': {'members': 'six'},
      'games missing': {'games': null},
      'games fraction': {'games': 2.5},
      'place zero': {'place': 0},
      'place negative': {'place': -1},
      'place text': {'place': 'first'},
      'place fraction': {'place': 1.5},
      'champion missing': {'champion': null},
      'champion text': {'champion': 'yes'},
    };
    for (final entry in badFields.entries) {
      test('rejects the whole list when ${entry.key}', () {
        expect(
          () => MyCupsModel.fromJson(
            myCupsJson(
              running: [
                cupSummaryJson(),
                cupSummaryJson(overrides: entry.value),
              ],
            ),
          ),
          throwsFormatException,
        );
        expect(
          () => MyCupsModel.fromJson(
            myCupsJson(finished: [cupSummaryJson(overrides: entry.value)]),
          ),
          throwsFormatException,
        );
      });
    }
  });

  group('get_cup', () {
    test('reads the standings in the server order', () {
      final cup = CupDetailModel.fromJson(standingsJson());

      expect(cup.id, 'cup-1');
      expect(cup.name, 'Friday');
      expect(cup.code, 'ABCD2345');
      expect(cup.endsIn, const Duration(seconds: 90000));
      expect(cup.games, 3);
      expect(cup.isFinished, isFalse);
      expect(cup.members.map((m) => m.id), ['m1', 'm2', 'm3', 'm4']);
      final omar = cup.members.first;
      expect(omar.displayName, 'Omar');
      expect(omar.avatarId, 'a03');
      expect(omar.isMe, isFalse);
      expect(omar.points, 7);
      expect(omar.place, 1);
    });

    test('a member who left is inactive and keeps the results', () {
      final left = sampleCup().members[2];
      expect(left.active, isFalse);
      expect(left.points, 1);
      expect(left.place, 3);
    });

    test('a deleted account has no name and no avatar', () {
      final deleted = sampleCup().members[3];
      expect(deleted.displayName, isNull);
      expect(deleted.avatarId, isNull);
      expect(deleted.isDeleted, isTrue);
      expect(deleted.place, isNull);
      expect(deleted.played, 0);
    });

    test('a member without games has a null place', () {
      final cup = CupDetailModel.fromJson(
        cupJson(members: [memberJson('m1', place: null, played: 0, points: 0)]),
      );
      expect(cup.members.single.place, isNull);
    });

    test('zero seconds left is a finished cup, with its champions', () {
      final cup = CupDetailModel.fromJson(
        cupJson(
          overrides: {'ends_in_seconds': 0},
          members: [
            memberJson('m1', champion: true),
            memberJson('m2', champion: true, place: 1),
            memberJson('m3', place: 3),
          ],
        ),
      );
      expect(cup.isFinished, isTrue);
      expect(cup.champions.map((m) => m.id), ['m1', 'm2']);
    });

    test('a cup without members is fine', () {
      final cup = CupDetailModel.fromJson(cupJson(members: []));
      expect(cup.members, isEmpty);
    });

    final bad = <String, Object?>{
      'not a map': 'x',
      'null': null,
      'a list': <Object?>[],
    };
    for (final entry in bad.entries) {
      test('rejects ${entry.key}', () {
        expect(
          () => CupDetailModel.fromJson(entry.value),
          throwsFormatException,
        );
      });
    }

    final badCup = <String, Map<String, Object?>>{
      'id missing': {'id': null},
      'id empty': {'id': ' '},
      'name missing': {'name': null},
      'name blank': {'name': ''},
      'code missing': {'code': null},
      'code empty': {'code': ''},
      'code number': {'code': 12345678},
      'seconds missing': {'ends_in_seconds': null},
      'seconds negative': {'ends_in_seconds': -5},
      'seconds text': {'ends_in_seconds': 'soon'},
      'games missing': {'games': null},
      'games negative': {'games': -1},
      'members missing': {'members': null},
      'members not a list': {'members': 'all'},
    };
    for (final entry in badCup.entries) {
      test('rejects a cup whose ${entry.key}', () {
        expect(
          () => CupDetailModel.fromJson(cupJson(overrides: entry.value)),
          throwsFormatException,
        );
      });
    }

    final badMember = <String, Map<String, Object?>>{
      'id missing': {'id': null},
      'id empty': {'id': ''},
      'name blank': {'display_name': '  '},
      'name number': {'display_name': 7},
      'avatar number': {'avatar_id': 3},
      'is_me missing': {'is_me': null},
      'is_me text': {'is_me': 'true'},
      'active missing': {'active': null},
      'active number': {'active': 1},
      'played missing': {'played': null},
      'played negative': {'played': -1},
      'played fraction': {'played': 1.2},
      'points missing': {'points': null},
      'points negative': {'points': -3},
      'points text': {'points': '7'},
      'place zero': {'place': 0},
      'place negative': {'place': -2},
      'place text': {'place': 'one'},
      'champion missing': {'champion': null},
      'champion text': {'champion': 'no'},
    };
    for (final entry in badMember.entries) {
      test('rejects the whole cup when a member\'s ${entry.key}', () {
        final member = memberJson('m2')..addAll(entry.value);
        expect(
          () => CupDetailModel.fromJson(
            cupJson(members: [memberJson('m1'), member]),
          ),
          throwsFormatException,
        );
      });
    }

    test('a member that is not a map rejects the cup', () {
      expect(
        () => CupDetailModel.fromJson(cupJson()..['members'] = ['x']),
        throwsFormatException,
      );
    });
  });

  group('get_room_cup and set_room_cup', () {
    test('reads a room with a cup and no result', () {
      final roomCup = RoomCupModel.fromJson(roomCupJson());

      expect(roomCup.cup?.id, 'cup-1');
      expect(roomCup.cup?.name, 'Friday');
      expect(roomCup.isMember, isTrue);
      expect(roomCup.membersInRoom, 4);
      expect(roomCup.result, isNull);
    });

    test('a counted result carries all five numbers', () {
      final result = RoomCupModel.fromJson(
        roomCupJson(result: resultJson()),
      ).result!;

      expect(result.counted, isTrue);
      expect(result.points, 3);
      expect(result.gamePlace, 1);
      expect(result.total, 7);
      expect(result.place, 2);
    });

    test('a game that did not count is just that', () {
      final result = RoomCupModel.fromJson(
        roomCupJson(result: resultJson(counted: false)),
      ).result!;

      expect(result.counted, isFalse);
      expect(result.points, 0);
      expect(result.gamePlace, isNull);
      expect(result.total, isNull);
      expect(result.place, isNull);
    });

    test('a room without a cup ignores everything else', () {
      final roomCup = RoomCupModel.fromJson({
        'cup': null,
        'is_member': true,
        'members_in_room': 'many',
        'result': 'garbage',
      });

      expect(roomCup.cup, isNull);
      expect(roomCup.isMember, isFalse);
      expect(roomCup.membersInRoom, 0);
      expect(roomCup.result, isNull);
    });

    test('a member who is not in the cup is read as such', () {
      expect(
        RoomCupModel.fromJson(roomCupJson(isMember: false)).isMember,
        isFalse,
      );
    });

    final bad = <String, Object?>{
      'not a map': 'x',
      'null': null,
      'no cup key': <String, Object?>{'is_member': true},
      'cup is text': {'cup': 'Friday'},
      'cup id missing': {
        'cup': {'name': 'Friday'},
        'is_member': true,
        'members_in_room': 1,
      },
      'cup id empty': {
        'cup': {'id': '', 'name': 'Friday'},
        'is_member': true,
        'members_in_room': 1,
      },
      'cup name blank': {
        'cup': {'id': 'c', 'name': ' '},
        'is_member': true,
        'members_in_room': 1,
      },
      'is_member missing': {
        'cup': {'id': 'c', 'name': 'F'},
        'members_in_room': 1,
      },
      'is_member text': {
        'cup': {'id': 'c', 'name': 'F'},
        'is_member': 'yes',
        'members_in_room': 1,
      },
      'members_in_room missing': {
        'cup': {'id': 'c', 'name': 'F'},
        'is_member': true,
      },
      'members_in_room negative': {
        'cup': {'id': 'c', 'name': 'F'},
        'is_member': true,
        'members_in_room': -1,
      },
      'members_in_room fraction': {
        'cup': {'id': 'c', 'name': 'F'},
        'is_member': true,
        'members_in_room': 2.5,
      },
    };
    for (final entry in bad.entries) {
      test('rejects ${entry.key}', () {
        expect(() => RoomCupModel.fromJson(entry.value), throwsFormatException);
      });
    }

    final badResult = <String, Object?>{
      'text': 'counted',
      'a list': <Object?>[],
      'counted missing': <String, Object?>{'points': 3},
      'counted text': {'counted': 'true'},
      'counted null': {'counted': null},
      'points missing': resultJson()..remove('points'),
      'points negative': resultJson(points: -1),
      'points too high': resultJson(points: 4),
      'points text': resultJson(points: '3'),
      'points fraction': resultJson(points: 1.5),
      'game_place missing': resultJson(gamePlace: null),
      'game_place zero': resultJson(gamePlace: 0),
      'game_place text': resultJson(gamePlace: 'first'),
      'total missing': resultJson(total: null),
      'total negative': resultJson(total: -2),
      'place missing': resultJson(place: null),
      'place zero': resultJson(place: 0),
      'place negative': resultJson(place: -1),
      'place fraction': resultJson(place: 2.5),
    };
    for (final entry in badResult.entries) {
      test('rejects a result with ${entry.key}', () {
        expect(
          () => RoomCupModel.fromJson(roomCupJson(result: entry.value)),
          throwsFormatException,
        );
      });
    }

    test('zero points and a total of zero are a normal result', () {
      final result = RoomCupModel.fromJson(
        roomCupJson(result: resultJson(points: 0, gamePlace: 4, total: 0)),
      ).result!;
      expect((result.points, result.gamePlace, result.total), (0, 4, 0));
    });
  });
}
