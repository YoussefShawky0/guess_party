import 'package:equatable/equatable.dart';
import 'package:guess_party/features/game/domain/entities/character.dart';

enum GamePhase { hints, voting, results }

/// The single player with strictly the most votes, or null when nobody voted
/// or the top spot is tied.
String? uniqueMostVotedPlayerId(Map<String, int> voteCounts) {
  var maxVotes = 0;
  for (final count in voteCounts.values) {
    if (count > maxVotes) maxVotes = count;
  }
  if (maxVotes == 0) return null;
  final top = voteCounts.entries
      .where((entry) => entry.value == maxVotes)
      .toList(growable: false);
  return top.length == 1 ? top.single.key : null;
}

class RoundInfo extends Equatable {
  static const Object _unset = Object();

  final String id;
  final String roomId;
  final String? imposterPlayerId;
  final Character? character;
  final int roundNumber;
  final GamePhase phase;
  final DateTime phaseEndTime;
  final bool imposterRevealed;
  final List<String> playerIds;
  final Map<String, String?> playerHints; // playerId -> hint
  final Map<String, String?> playerVotes; // voterId -> votedPlayerId
  final int submittedVoteCount;
  final int requiredVoteCount;

  /// Ids of the players who have voted, never for whom. Null when the server
  /// does not say (older server): then only the counts are known.
  final Set<String>? voterIds;
  final int? revision;

  const RoundInfo({
    required this.id,
    required this.roomId,
    required this.imposterPlayerId,
    required this.character,
    required this.roundNumber,
    required this.phase,
    required this.phaseEndTime,
    required this.imposterRevealed,
    required this.playerIds,
    required this.playerHints,
    required this.playerVotes,
    this.submittedVoteCount = 0,
    this.requiredVoteCount = 0,
    this.voterIds,
    this.revision,
  });

  bool isImposter(String playerId) => playerId == imposterPlayerId;

  bool get hasVisibleImposter => imposterPlayerId != null;

  /// True when the group's unique top-voted player is the imposter.
  bool get imposterCaught =>
      imposterPlayerId != null &&
      uniqueMostVotedPlayerId(voteCounts) == imposterPlayerId;

  bool get hasVisibleCharacter => character != null;

  bool get allRequiredVotesSubmitted =>
      requiredVoteCount > 0 && submittedVoteCount >= requiredVoteCount;

  String? getPlayerVote(String playerId) => playerVotes[playerId];

  /// Returns a map of playerId → number of votes received in this round.
  Map<String, int> get voteCounts {
    final counts = <String, int>{};
    for (final votedPlayerId in playerVotes.values) {
      if (votedPlayerId != null) {
        counts[votedPlayerId] = (counts[votedPlayerId] ?? 0) + 1;
      }
    }
    return counts;
  }

  /// This round with the voters [shown] already had. A voter never leaves a
  /// round, so an older answer, or one from an older server, cannot take a
  /// tick away.
  RoundInfo keepingVotersOf(RoundInfo shown) {
    final known = shown.voterIds;
    if (shown.id != id || known == null) return this;
    return copyWith(voterIds: {...known, ...?voterIds});
  }

  RoundInfo copyWith({
    String? id,
    String? roomId,
    Object? imposterPlayerId = _unset,
    Object? character = _unset,
    int? roundNumber,
    GamePhase? phase,
    DateTime? phaseEndTime,
    bool? imposterRevealed,
    List<String>? playerIds,
    Map<String, String?>? playerHints,
    Map<String, String?>? playerVotes,
    int? submittedVoteCount,
    int? requiredVoteCount,
    Object? voterIds = _unset,
    int? revision,
  }) {
    return RoundInfo(
      id: id ?? this.id,
      roomId: roomId ?? this.roomId,
      imposterPlayerId: identical(imposterPlayerId, _unset)
          ? this.imposterPlayerId
          : imposterPlayerId as String?,
      character: identical(character, _unset)
          ? this.character
          : character as Character?,
      roundNumber: roundNumber ?? this.roundNumber,
      phase: phase ?? this.phase,
      phaseEndTime: phaseEndTime ?? this.phaseEndTime,
      imposterRevealed: imposterRevealed ?? this.imposterRevealed,
      playerIds: playerIds ?? this.playerIds,
      playerHints: playerHints ?? this.playerHints,
      playerVotes: playerVotes ?? this.playerVotes,
      submittedVoteCount: submittedVoteCount ?? this.submittedVoteCount,
      requiredVoteCount: requiredVoteCount ?? this.requiredVoteCount,
      voterIds: identical(voterIds, _unset)
          ? this.voterIds
          : voterIds as Set<String>?,
      revision: revision ?? this.revision,
    );
  }

  @override
  List<Object?> get props => [
    id,
    roomId,
    imposterPlayerId,
    character,
    roundNumber,
    phase,
    phaseEndTime,
    imposterRevealed,
    playerIds,
    playerHints,
    playerVotes,
    submittedVoteCount,
    requiredVoteCount,
    voterIds,
    revision,
  ];
}
