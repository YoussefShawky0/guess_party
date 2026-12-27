import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/auth/data/models/player_model.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/presentation/views/widgets/game_over_ranking.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/shared/design/name_color.dart';
import 'package:guess_party/shared/design/victory_move.dart';

Map<String, dynamic> _row([Map<String, dynamic> more = const {}]) => {
  'id': 'p1',
  'room_id': 'r1',
  'user_id': 'u1',
  'username': 'Salma',
  'score': 0,
  'is_host': false,
  ...more,
};

Player _player(
  String id, {
  VictoryMove move = VictoryMove.none,
  NameColor color = NameColor.none,
}) => Player(
  id: id,
  roomId: 'r',
  userId: 'u$id',
  username: id,
  score: 0,
  isHost: false,
  frameId: FrameId.royal,
  nameColor: color,
  victoryMove: move,
);

void main() {
  group('the players row', () {
    test('reads the name colour and the victory dance', () {
      final player = PlayerModel.fromJson(
        _row({'name_color': 'gold', 'victory_id': 'pyramid'}),
      );
      expect(player.nameColor, NameColor.gold);
      expect(player.victoryMove, VictoryMove.pyramid);
    });

    test('missing, null, unknown and wrongly typed values become none', () {
      for (final more in <Map<String, dynamic>>[
        {},
        {'name_color': null, 'victory_id': null},
        {'name_color': 'rainbow', 'victory_id': 'volcano'},
        {'name_color': 7, 'victory_id': true},
        {'name_color': 'none', 'victory_id': 'none'},
      ]) {
        final player = PlayerModel.fromJson(_row(more));
        expect(player.nameColor, NameColor.none, reason: '$more');
        expect(player.victoryMove, VictoryMove.none, reason: '$more');
      }
    });

    test('both travel through the entity, equality and the cache', () {
      final model = PlayerModel.fromJson(
        _row({'name_color': 'gold', 'victory_id': 'pyramid'}),
      );
      expect(model.toEntity().props, model.props);
      expect(
        model.toEntity(),
        isNot(PlayerModel.fromJson(_row({'name_color': 'gold'})).toEntity()),
      );
      final again = PlayerModel.fromJson(model.toJson());
      expect(again, model);
      expect(again.nameColor, NameColor.gold);
      expect(again.victoryMove, VictoryMove.pyramid);
    });
  });

  group('Shared-Device seats', () {
    final seats = [
      _player('a', move: VictoryMove.pyramid, color: NameColor.gold),
      _player('b', move: VictoryMove.pyramid, color: NameColor.gold),
    ];

    test('keep no name colour or dance, not even the owner', () {
      final shared = sharedDeviceSeats(seats, 'ua');
      for (final seat in shared) {
        expect(seat.nameColor, NameColor.none);
        expect(seat.victoryMove, VictoryMove.none);
      }
      // The owner still keeps the frame.
      expect(shared[0].frameId, FrameId.royal);
      expect(shared[1].frameId, FrameId.plain);
    });
  });

  group('the gold of a name', () {
    // Every surface a name is drawn on, with its real background.
    final surfaces = {
      'dark page': AppColorsTheme.dark.background,
      'dark card': AppColorsTheme.dark.surface,
      'dark card bg': AppColorsTheme.dark.cardBg,
      'light page': AppColorsTheme.light.background,
      'light card': AppColorsTheme.light.surface,
      'light card bg': AppColorsTheme.light.cardBg,
      'chat bubble': AppColors.surface,
      'white': Colors.white,
    };

    test('a normal name keeps its own colour', () {
      expect(NameColor.none.on(Colors.white), isNull);
    });

    for (final MapEntry(:key, :value) in surfaces.entries) {
      test('reads at 4.5:1 on the $key', () {
        final colour = NameColor.gold.on(value)!;
        expect(NameColor.contrast(colour, value), greaterThanOrEqualTo(4.5));
      });
    }

    test('the bright gold on dark and the darker gold on light', () {
      expect(
        NameColor.gold.on(AppColorsTheme.dark.background),
        AppColors.rewardGold,
      );
      expect(
        NameColor.gold.on(AppColorsTheme.light.surface),
        NameColor.goldOnLight,
      );
    });

    test('the blue stage of the profile keeps the bright gold', () {
      expect(NameColor.gold.on(AppColors.stageTalk), AppColors.rewardGold);
      // The name there is 30 px bold: large text needs 3:1.
      expect(
        NameColor.contrast(AppColors.rewardGold, AppColors.stageTalk),
        greaterThanOrEqualTo(3),
      );
    });

    test('an unknown id is none', () {
      expect(NameColor.fromId('rainbow'), NameColor.none);
      expect(NameColor.fromId(null), NameColor.none);
      expect(VictoryMove.fromId('volcano'), VictoryMove.none);
    });
  });

  group('who dances', () {
    List<RankedPlayer> ranked(Map<String, int> scores, Set<String> carriers) =>
        rankGameOverPlayers([
          for (final id in scores.keys)
            _player(
              id,
              move: carriers.contains(id)
                  ? VictoryMove.pyramid
                  : VictoryMove.none,
            ),
        ], scores);

    List<String> ids(List<RankedPlayer> standings) => [
      for (final entry in standings) entry.player.id,
    ];

    test('a lone winner with the pyramid stays first', () {
      final standings = ranked({'a': 30, 'b': 20}, {'a'});
      expect(dancingWinnerFirst(standings), standings);
    });

    test('the first tied winner who carries it takes the middle', () {
      final standings = ranked(
        {'a': 30, 'b': 30, 'c': 30, 'd': 10},
        {'b', 'c'},
      );
      final ordered = dancingWinnerFirst(standings);
      expect(ids(ordered), ['b', 'a', 'c', 'd']);
      // Places and scores stay as they are.
      expect([for (final e in ordered) e.place], [1, 1, 1, 4]);
      expect([for (final e in ordered) e.score], [30, 30, 30, 10]);
    });

    test('a carrier of a lower place never moves', () {
      final standings = ranked({'a': 30, 'b': 20}, {'b'});
      expect(ids(dancingWinnerFirst(standings)), ['a', 'b']);
    });

    test('nobody dances at zero points', () {
      final standings = ranked({'a': 0, 'b': 0}, {'b'});
      expect(ids(dancingWinnerFirst(standings)), ['a', 'b']);
    });

    test('a tie without a carrier keeps the order', () {
      final standings = ranked({'a': 30, 'b': 30}, {});
      expect(ids(dancingWinnerFirst(standings)), ['a', 'b']);
    });

    test('an empty table is fine', () {
      expect(dancingWinnerFirst(const []), isEmpty);
    });
  });
}
