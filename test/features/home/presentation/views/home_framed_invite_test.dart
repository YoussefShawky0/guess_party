import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/friends/domain/entities/friend_person.dart';
import 'package:guess_party/features/friends/domain/entities/friend_room_invite.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

import '../../../../helpers/game_ui_helpers.dart';
import '../../../../helpers/home_view_harness.dart';

final _framedInvite = FriendRoomInvite(
  id: 'i1',
  roomId: 'room-1',
  inviter: const FriendPerson(
    userId: 'u-inviter',
    displayName: 'Sara',
    avatarId: 'a07',
    frameId: FrameId.laurel,
  ),
  expiresIn: const Duration(minutes: 20),
);

void main() {
  setUpAll(loadGameFonts);

  // The invite card of Home puts the face in a fixed slot, so a frame there
  // must not overflow or push the card out of shape.
  for (final size in const [Size(320, 568), Size(360, 780), Size(430, 932)]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      for (final locale in const [Locale('ar'), Locale('en')]) {
        testWidgets(
          'a framed inviter at ${size.width.toInt()}x${size.height.toInt()} '
          'x$scale ${locale.languageCode}',
          (tester) async {
            await pumpHome(
              tester,
              size: size,
              textScale: scale,
              locale: locale,
              invites: [_framedInvite],
            );
            expect(tester.takeException(), isNull);
            expect(find.byType(PlayerAvatar), findsWidgets);
            final inviter = tester.widgetList<PlayerAvatar>(
              find.byType(PlayerAvatar),
            );
            expect(
              inviter.any((avatar) => avatar.frameId == FrameId.laurel),
              isTrue,
            );
          },
        );
      }
    }
  }
}
