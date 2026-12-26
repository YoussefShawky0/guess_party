import 'package:guess_party/features/stats/domain/badge_id.dart';
import 'package:guess_party/features/stats/domain/entities/player_stats.dart';

class PlayerStatsModel extends PlayerStats {
  const PlayerStatsModel({
    required super.gamesPlayed,
    required super.gamesWon,
    required super.roundsPlayed,
    required super.roundsAsImposter,
    required super.imposterEscapes,
    required super.correctVotes,
    super.earnedBadges,
  });

  /// Missing or non-numeric keys count as 0. "badges" may be missing, not a
  /// list, or hold unknown ids: those are ignored.
  factory PlayerStatsModel.fromJson(Map<String, dynamic> json) {
    int read(String key) {
      final value = json[key];
      return value is num ? value.toInt() : 0;
    }

    final badges = json['badges'];
    final earned = <BadgeId>{
      if (badges is List)
        for (final raw in badges)
          for (final id in BadgeId.values)
            if (raw == id.name) id,
    };

    return PlayerStatsModel(
      gamesPlayed: read('games_played'),
      gamesWon: read('games_won'),
      roundsPlayed: read('rounds_played'),
      roundsAsImposter: read('rounds_as_imposter'),
      imposterEscapes: read('imposter_escapes'),
      correctVotes: read('correct_votes'),
      earnedBadges: earned,
    );
  }
}
