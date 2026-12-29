import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/constants/game_constants.dart';
import 'package:guess_party/core/router/session_end_redirect.dart';

class _Location extends ChangeNotifier {
  void changed() => notifyListeners();
}

void main() {
  group('isSharedDeviceTable', () {
    test('the shared-device game page is a table', () {
      expect(
        isSharedDeviceTable(Uri.parse('/room/r1/local-game'), null),
        isTrue,
      );
    });

    test('the online game page is not', () {
      expect(isSharedDeviceTable(Uri.parse('/room/r1/game'), null), isFalse);
    });

    test('results are a table only for a shared-device game', () {
      final results = Uri.parse('/room/r1/game-over');
      expect(
        isSharedDeviceTable(results, {'gameMode': GameConstants.gameModeLocal}),
        isTrue,
      );
      expect(
        isSharedDeviceTable(results, {
          'gameMode': GameConstants.gameModeOnline,
        }),
        isFalse,
      );
      expect(isSharedDeviceTable(results, null), isFalse);
    });

    test('other pages are not', () {
      expect(isSharedDeviceTable(Uri.parse('/home'), null), isFalse);
      expect(isSharedDeviceTable(Uri.parse('/room/r1/waiting'), null), isFalse);
    });
  });

  group('SessionEndRedirect', () {
    late _Location location;
    late bool atTable;
    late int signIns;
    late bool hasSession;
    late SessionEndRedirect redirect;

    setUp(() {
      location = _Location();
      atTable = false;
      signIns = 0;
      hasSession = false;
      redirect = SessionEndRedirect(
        location: location,
        atSharedTable: () => atTable,
        goToSignIn: () => signIns++,
        hasSession: () => hasSession,
      );
    });

    tearDown(() {
      redirect.dispose();
      location.dispose();
    });

    test('goes to sign-in at once away from a shared-device table', () {
      redirect.sessionEnded();

      expect(signIns, 1);
    });

    test('lets a shared-device table finish and goes when it is left', () {
      atTable = true;
      redirect.sessionEnded();
      expect(signIns, 0);

      // The table moves between its own pages: still waiting.
      location.changed();
      expect(signIns, 0);

      atTable = false;
      location.changed();
      expect(signIns, 1);

      location.changed();
      expect(signIns, 1, reason: 'only once');
    });

    test('a new session cancels the waiting move', () {
      atTable = true;
      redirect.sessionEnded();

      redirect.sessionStarted();
      atTable = false;
      location.changed();

      expect(signIns, 0);
    });

    test('a session found right before the move cancels it', () {
      atTable = true;
      redirect.sessionEnded();

      atTable = false;
      hasSession = true;
      location.changed();

      expect(signIns, 0);
    });

    test('a second session end while waiting does not add another', () {
      atTable = true;
      redirect.sessionEnded();
      redirect.sessionEnded();

      atTable = false;
      location.changed();

      expect(signIns, 1);
    });
  });
}
