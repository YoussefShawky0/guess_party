import 'package:guess_party/features/cups/data/models/cup_json.dart';
import 'package:guess_party/features/cups/domain/entities/cup_summary.dart';

class CupSummaryModel extends CupSummary {
  const CupSummaryModel._({
    required super.id,
    required super.name,
    required super.endsIn,
    required super.members,
    required super.games,
    required super.place,
    required super.champion,
  });

  factory CupSummaryModel.fromJson(Object? json) {
    if (json is Map) {
      final id = filledText(json['id']);
      final name = filledText(json['name']);
      final seconds = wholeCount(json['ends_in_seconds']);
      final members = wholeCount(json['members']);
      final games = wholeCount(json['games']);
      final rawPlace = json['place'];
      final place = wholePlace(rawPlace);
      final champion = json['champion'];
      if (id != null &&
          name != null &&
          seconds != null &&
          members != null &&
          games != null &&
          (rawPlace == null || place != null) &&
          champion is bool) {
        return CupSummaryModel._(
          id: id,
          name: name,
          endsIn: Duration(seconds: seconds),
          members: members,
          games: games,
          place: place,
          champion: champion,
        );
      }
    }
    throw const FormatException('Invalid cup summary');
  }
}

class MyCupsModel extends MyCups {
  const MyCupsModel._({required super.running, required super.finished});

  /// One malformed cup rejects the whole answer: a list that quietly leaves a
  /// cup out would be wrong about where the group stands.
  factory MyCupsModel.fromJson(Object? json) {
    if (json is Map && json['running'] is List && json['finished'] is List) {
      return MyCupsModel._(
        running: List.unmodifiable([
          for (final row in json['running'] as List)
            CupSummaryModel.fromJson(row),
        ]),
        finished: List.unmodifiable([
          for (final row in json['finished'] as List)
            CupSummaryModel.fromJson(row),
        ]),
      );
    }
    throw const FormatException('Invalid my cups');
  }
}
