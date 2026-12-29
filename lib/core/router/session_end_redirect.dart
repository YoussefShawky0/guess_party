import 'package:flutter/foundation.dart';
import 'package:guess_party/core/constants/game_constants.dart';

final _localGame = RegExp(r'^/room/[^/]+/local-game$');
final _results = RegExp(r'^/room/[^/]+/game-over$');

/// Whether the page is a Shared-Device round or its results: one phone, the
/// whole group around it.
bool isSharedDeviceTable(Uri location, Object? extra) {
  if (_localGame.hasMatch(location.path)) return true;
  return _results.hasMatch(location.path) &&
      extra is Map &&
      extra['gameMode'] == GameConstants.gameModeLocal;
}

/// Sends the player to sign-in after the session ended, but not out of a
/// Shared-Device round: the group keeps the screen and the move comes when
/// they leave the table.
class SessionEndRedirect {
  SessionEndRedirect({
    required Listenable location,
    required bool Function() atSharedTable,
    required void Function() goToSignIn,
  }) : _location = location,
       _atSharedTable = atSharedTable,
       _goToSignIn = goToSignIn;

  final Listenable _location;
  final bool Function() _atSharedTable;
  final void Function() _goToSignIn;
  bool _waiting = false;

  void sessionEnded() {
    if (!_atSharedTable()) return _goToSignIn();
    if (_waiting) return;
    _waiting = true;
    _location.addListener(_onLocation);
  }

  void _onLocation() {
    if (_atSharedTable()) return;
    dispose();
    _goToSignIn();
  }

  void dispose() {
    if (!_waiting) return;
    _waiting = false;
    _location.removeListener(_onLocation);
  }
}
