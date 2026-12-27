import 'package:flutter/material.dart';
import 'package:guess_party/features/friends/domain/entities/friend_person.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

/// A person's avatar, resolved with the same seed rooms use (the user id), so
/// someone looks the same here and in a room.
class FriendPersonAvatar extends StatelessWidget {
  const FriendPersonAvatar({super.key, required this.person, this.size = 44});

  final FriendPerson person;
  final double size;

  @override
  Widget build(BuildContext context) {
    // A frame is painted outside the face: keep room for it on every side so
    // that it touches neither the name nor the next row.
    return Padding(
      padding: EdgeInsets.all(PlayerAvatar.roomFor(size, person.frameId)),
      child: PlayerAvatar(
        name: person.displayName,
        size: size,
        avatarId: AvatarCatalog.resolve(person.avatarId, seed: person.userId),
        frameId: person.frameId,
      ),
    );
  }
}
