import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/game/data/models/vote_state_model.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';

import '../../../../helpers/online_round_helpers.dart';

Map<String, dynamic> _json({Object? voters = _absent}) => {
  'votes': <String, dynamic>{},
  'submitted_count': 2,
  'required_count': 4,
  'all_required_submitted': false,
  if (!identical(voters, _absent)) 'voter_ids': voters,
};

const Object _absent = Object();

void main() {
  group('VoteStateModel voter_ids', () {
    test('a missing or null key means the server does not say', () {
      expect(VoteStateModel.fromJson(_json()).voterIds, isNull);
      expect(VoteStateModel.fromJson(_json(voters: null)).voterIds, isNull);
    });

    test('an empty array is a known, empty set: not null', () {
      expect(VoteStateModel.fromJson(_json(voters: [])).voterIds, isEmpty);
    });

    test('ids are read as a set', () {
      final state = VoteStateModel.fromJson(_json(voters: ['p1', 'p2', 'p1']));
      expect(state.voterIds, {'p1', 'p2'});
    });

    test('equality sees voter ids', () {
      final a = VoteStateModel.fromJson(_json(voters: ['p1']));
      final b = VoteStateModel.fromJson(_json(voters: ['p1']));
      final c = VoteStateModel.fromJson(_json(voters: ['p2']));
      expect(a, b);
      expect(a, isNot(c));
      expect(a, isNot(VoteStateModel.fromJson(_json())));
    });
  });

  group('RoundInfo voterIds', () {
    final base = onlineRound(phase: GamePhase.voting);

    test('copyWith keeps, replaces and clears them', () {
      final withIds = base.copyWith(voterIds: {'p1'});
      expect(withIds.copyWith(submittedVoteCount: 3).voterIds, {'p1'});
      expect(withIds.copyWith(voterIds: {'p2'}).voterIds, {'p2'});
      expect(withIds.copyWith(voterIds: null).voterIds, isNull);
    });

    test('equality sees voter ids', () {
      expect(base.copyWith(voterIds: {'p1'}), base.copyWith(voterIds: {'p1'}));
      expect(
        base.copyWith(voterIds: {'p1'}),
        isNot(base.copyWith(voterIds: {'p2'})),
      );
      expect(base.copyWith(voterIds: {'p1'}), isNot(base));
    });

    test('an older answer cannot remove a tick', () {
      final shown = base.copyWith(voterIds: {'p1', 'p2'});
      // Older read: fewer voters.
      expect(base.copyWith(voterIds: {'p1'}).keepingVotersOf(shown).voterIds, {
        'p1',
        'p2',
      });
      // Older server: no list at all.
      expect(base.keepingVotersOf(shown).voterIds, {'p1', 'p2'});
    });

    test('a newer answer adds ticks', () {
      final shown = base.copyWith(voterIds: {'p1'});
      expect(
        base.copyWith(voterIds: {'p1', 'p3'}).keepingVotersOf(shown).voterIds,
        {'p1', 'p3'},
      );
    });

    test('nothing is invented when the shown round did not know', () {
      final fresh = base.copyWith(voterIds: {'p1'});
      expect(fresh.keepingVotersOf(base).voterIds, {'p1'});
      expect(base.keepingVotersOf(base).voterIds, isNull);
    });

    test('another round keeps its own voters', () {
      final shown = base.copyWith(voterIds: {'p1', 'p2'});
      final next = onlineRound(
        id: 'round-2',
        phase: GamePhase.voting,
      ).copyWith(voterIds: {'p3'});
      expect(next.keepingVotersOf(shown).voterIds, {'p3'});
    });
  });
}
