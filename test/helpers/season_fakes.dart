import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/features/season/domain/entities/season_album.dart';
import 'package:guess_party/features/season/domain/entities/season_snapshot.dart';
import 'package:guess_party/features/season/domain/repositories/season_repository.dart';
import 'package:guess_party/features/season/presentation/cubit/season_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The server's "now" in the snapshots below: 12 days left of January.
final seasonNow = DateTime.utc(2027, 1, 20, 18);

/// What `private.season_snapshot` answers before the first season starts: the
/// season is listed, but it has no items and no road to walk.
const prelaunchJson = <String, dynamic>{
  'server_now': '2026-12-28T10:15:30.123456+00:00',
  'coins': 0,
  'road_season_id': null,
  'name_color': null,
  'victory_id': null,
  'extras': [],
  'delta': {'coins': 0, 'steps': 0, 'milestones': []},
  'seasons': [
    {
      'id': 'pharaohs',
      'starts_at': '2026-12-31T22:00:00+00:00',
      'ends_at': '2027-01-31T22:00:00+00:00',
      'status': 'upcoming',
      'steps': 0,
      'completed_at': null,
      'items': [],
    },
  ],
};

/// The exact example of `specs/013-seasons/plan.md`.
const contractJson = <String, dynamic>{
  'server_now': '2027-01-20T18:00:00+00:00',
  'coins': 166,
  'road_season_id': 'pharaohs',
  'name_color': 'gold',
  'victory_id': null,
  'extras': ['gold'],
  'delta': {'coins': 3, 'steps': 1, 'milestones': []},
  'seasons': [
    {
      'id': 'pharaohs',
      'starts_at': '2026-12-31T22:00:00+00:00',
      'ends_at': '2027-01-31T22:00:00+00:00',
      'status': 'current',
      'steps': 13,
      'completed_at': null,
      'items': [
        {
          'id': 'mummy',
          'kind': 'avatar',
          'look_id': 'a50',
          'price': 75,
          'owned': true,
        },
        {
          'id': 'hippo',
          'kind': 'avatar',
          'look_id': 'a51',
          'price': 90,
          'owned': false,
        },
        {
          'id': 'croc',
          'kind': 'avatar',
          'look_id': 'a52',
          'price': 105,
          'owned': false,
        },
        {
          'id': 'pyramid',
          'kind': 'victory',
          'look_id': 'pyramid',
          'price': 170,
          'owned': false,
        },
        {
          'id': 'cat',
          'kind': 'legendary',
          'look_id': 'a53',
          'price': null,
          'owned': false,
        },
        {
          'id': 'royal',
          'kind': 'frame',
          'look_id': 'royal',
          'price': null,
          'owned': false,
        },
      ],
    },
  ],
};

SeasonItem _item(
  String id,
  SeasonItemKind kind,
  String look,
  int? price,
  bool owned,
) => SeasonItem(id: id, kind: kind, lookId: look, price: price, owned: owned);

/// The pharaohs season as in the approved drawings: 13 steps, 166 coins, the
/// mummy owned. [owned] lists more owned item ids.
SeasonSnapshot seasonSnapshot({
  int coins = 166,
  int steps = 13,
  SeasonStatus status = SeasonStatus.current,
  Set<String> owned = const {'mummy'},
  DateTime? completedAt,
  DateTime? now,
  String? roadSeasonId = 'pharaohs',
  SeasonDelta delta = const SeasonDelta(),
  int mummyPrice = 75,
  List<Season> more = const [],
  String? nameColor,
  String? victoryId,
  List<String> extras = const [],
}) {
  final upcoming = status == SeasonStatus.upcoming;
  return SeasonSnapshot(
    serverNow: now ?? seasonNow,
    coins: coins,
    roadSeasonId: roadSeasonId,
    nameColor: nameColor,
    victoryId: victoryId,
    extras: extras,
    delta: delta,
    seasons: [
      Season(
        id: 'pharaohs',
        startsAt: DateTime.utc(2026, 12, 31, 22),
        endsAt: DateTime.utc(2027, 1, 31, 22),
        status: status,
        steps: steps,
        completedAt: completedAt,
        items: upcoming
            ? const []
            : [
                _item(
                  'mummy',
                  SeasonItemKind.avatar,
                  'a50',
                  mummyPrice,
                  owned.contains('mummy'),
                ),
                _item(
                  'hippo',
                  SeasonItemKind.avatar,
                  'a51',
                  90,
                  owned.contains('hippo'),
                ),
                _item(
                  'croc',
                  SeasonItemKind.avatar,
                  'a52',
                  105,
                  owned.contains('croc'),
                ),
                _item(
                  'pyramid',
                  SeasonItemKind.victory,
                  'pyramid',
                  170,
                  owned.contains('pyramid'),
                ),
                _item(
                  'cat',
                  SeasonItemKind.legendary,
                  'a53',
                  null,
                  owned.contains('cat'),
                ),
                _item(
                  'royal',
                  SeasonItemKind.frame,
                  'royal',
                  null,
                  owned.contains('royal'),
                ),
              ],
      ),
      ...more,
    ],
  );
}

/// A server that answers every call from [read] (and saves from [save]).
class FakeSeasonRepository implements SeasonRepository {
  FakeSeasonRepository(this.read);

  FakeSeasonRepository.answering(SeasonSnapshot snapshot)
    : read = (() async => Right(snapshot));

  ResultFuture<SeasonSnapshot> Function() read;
  ResultFuture<SeasonSnapshot> Function()? save;
  ResultFuture<SeasonAlbum> Function(String userId)? album;
  int syncs = 0;
  final bought = <(String, int)>[];
  final roads = <String>[];
  final extras = <({String? nameColor, String? victoryId})>[];

  static ResultFuture<SeasonSnapshot> refusing(SeasonRefusal refusal) async =>
      Left(SeasonFailure(refusal));

  @override
  ResultFuture<SeasonSnapshot> sync() {
    syncs++;
    return read();
  }

  @override
  ResultFuture<SeasonSnapshot> buyItem(String itemId, int price) {
    bought.add((itemId, price));
    return (save ?? read)();
  }

  @override
  ResultFuture<SeasonSnapshot> setRoad(String seasonId) {
    roads.add(seasonId);
    return (save ?? read)();
  }

  @override
  ResultFuture<SeasonSnapshot> setExtras({
    String? nameColor,
    String? victoryId,
  }) {
    extras.add((nameColor: nameColor, victoryId: victoryId));
    return (save ?? read)();
  }

  @override
  ResultFuture<SeasonAlbum> friendAlbum(String userId) =>
      album?.call(userId) ??
      Future.value(const Left(SeasonFailure(SeasonRefusal.albumUnavailable)));
}

/// The one account of the home tests, whose id is u1.
class FixedSeasonUser extends SwitchableUser {
  FixedSeasonUser() : super('u1');
}

/// An account that can sign in and out.
class SwitchableUser implements CurrentUserSource {
  SwitchableUser([this.currentUserId = 'u1']);

  final _changes = StreamController<String?>.broadcast();

  @override
  String? currentUserId;

  @override
  Stream<String?> get userIdChanges => _changes.stream;

  void switchTo(String? id) {
    currentUserId = id;
    _changes.add(id);
  }
}

/// A Cubit that has finished its first read.
Future<SeasonCubit> loadedSeason(
  FakeSeasonRepository repository, {
  CurrentUserSource? users,
  DateTime Function()? now,
}) async {
  // The Cubit reads the device preferences; without a mock that never ends.
  SharedPreferences.setMockInitialValues({});
  final cubit = SeasonCubit(
    repository: repository,
    users: users ?? SwitchableUser(),
    now: now ?? DateTime.now,
  );
  await cubit.sync();
  return cubit;
}
