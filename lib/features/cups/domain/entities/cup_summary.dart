import 'package:equatable/equatable.dart';

/// One line of "my cups": a cup I am in, as `get_my_cups` lists it.
class CupSummary extends Equatable {
  const CupSummary({
    required this.id,
    required this.name,
    required this.endsIn,
    required this.members,
    required this.games,
    required this.place,
    required this.champion,
  });

  final String id;
  final String name;

  /// Time left when the data arrived; zero for a finished cup. The phone does
  /// not tick it down.
  final Duration endsIn;

  /// Active members.
  final int members;

  /// Cup games recorded so far.
  final int games;

  /// My place, 1 or more. Null while the cup has no games.
  final int? place;

  /// I am one of the champions (only possible once the cup has finished).
  final bool champion;

  @override
  List<Object?> get props => [
    id,
    name,
    endsIn,
    members,
    games,
    place,
    champion,
  ];
}

class MyCups extends Equatable {
  const MyCups({required this.running, required this.finished});

  /// The cup that ends first comes first.
  final List<CupSummary> running;

  /// Latest first.
  final List<CupSummary> finished;

  bool get isEmpty => running.isEmpty && finished.isEmpty;

  @override
  List<Object?> get props => [running, finished];
}
