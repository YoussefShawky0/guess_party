import 'package:equatable/equatable.dart';
import 'package:guess_party/shared/design/frame_id.dart';

class CupMember extends Equatable {
  const CupMember({
    required this.id,
    required this.displayName,
    required this.avatarId,
    this.frameId = FrameId.plain,
    required this.isMe,
    required this.active,
    required this.played,
    required this.points,
    required this.place,
    required this.champion,
  });

  /// The cup membership, not an account: it stays when the account is gone.
  final String id;

  /// Null for a deleted account: show an anonymous line.
  final String? displayName;
  final String? avatarId;
  final FrameId frameId;
  final bool isMe;

  /// False after leaving. Results stay and still count.
  final bool active;

  /// Cup games this member counted in.
  final int played;

  /// Points of the best 5 cup games.
  final int points;

  /// 1 or more; null for a member without games.
  final int? place;
  final bool champion;

  bool get isDeleted => displayName == null;

  @override
  List<Object?> get props => [
    id,
    displayName,
    avatarId,
    frameId,
    isMe,
    active,
    played,
    points,
    place,
    champion,
  ];
}

/// A cup with its standings, as `get_cup` reports it.
class CupDetail extends Equatable {
  const CupDetail({
    required this.id,
    required this.name,
    required this.code,
    required this.endsIn,
    required this.games,
    required this.members,
  });

  final String id;
  final String name;

  /// The join code, as the server writes it (8 characters).
  final String code;

  /// Time left when the data arrived; zero once the cup has ended.
  final Duration endsIn;
  final int games;

  /// By place, then name; the server's order is kept.
  final List<CupMember> members;

  /// `get_cup` has no "finished" flag: a cup with no time left is finished.
  bool get isFinished => endsIn == Duration.zero;

  List<CupMember> get champions => [
    for (final member in members)
      if (member.champion) member,
  ];

  @override
  List<Object?> get props => [id, name, code, endsIn, games, members];
}
