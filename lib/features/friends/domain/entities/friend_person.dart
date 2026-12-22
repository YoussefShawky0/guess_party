import 'package:equatable/equatable.dart';

/// Another account as friends screens show it. Never carries a friend code.
class FriendPerson extends Equatable {
  final String userId;
  final String displayName;

  /// Catalog id; null when none was chosen.
  final String? avatarId;

  const FriendPerson({
    required this.userId,
    required this.displayName,
    this.avatarId,
  });

  @override
  List<Object?> get props => [userId, displayName, avatarId];
}
