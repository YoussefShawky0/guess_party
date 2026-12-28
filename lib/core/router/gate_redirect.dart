import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/router/terms_redirect.dart';
import 'package:guess_party/core/services/app_version_service.dart';
import 'package:guess_party/core/services/terms_service.dart';
import 'package:guess_party/features/room/domain/entities/rematch_seed.dart';

/// The one gate in front of every page, in this order:
/// 1. the reset-password and rules pages are always free;
/// 2. a too-old app goes to the update page, except on a game in progress;
/// 3. the rules gate ([termsRedirect]);
/// 4. the wanted page.
///
/// The wanted place travels in `from`, with its query.
class GateRedirect {
  GateRedirect(this._version, this._terms);

  final AppVersionService _version;
  final TermsService _terms;

  /// The create-room location a rematch host arrived at. The router forgets a
  /// page's `extra` when a listenable asks it to check again, and the host
  /// must not be thrown out of the rematch by that.
  String? _rematch;

  /// Whether the last page asked for was the rematch host's create-room page.
  bool get inRematch => _rematch != null;

  String? call(GoRouterState state) {
    final path = state.uri.path;
    if (path == AppRoutes.resetPassword || path == AppRoutes.rules) return null;

    final inGame = _inGame(state);
    if (!_version.updateRequired) {
      // The gate opened (or was never closed): the update page has no use now.
      if (path == AppRoutes.updateRequired) {
        return safeTarget(state.uri.queryParameters['from']);
      }
    } else if (path == AppRoutes.updateRequired) {
      return null;
    } else if (!inGame) {
      final gatePage =
          path == AppRoutes.splash ||
          path == AppRoutes.terms ||
          path == AppRoutes.updateRequired;
      return gateVia(
        AppRoutes.updateRequired,
        gatePage ? state.uri.queryParameters['from'] : state.uri.toString(),
      );
    }
    return termsRedirect(_terms, state);
  }

  /// A game in progress is never interrupted. The rematch host's create-room
  /// page belongs to it.
  bool _inGame(GoRouterState state) {
    final location = state.uri.toString();
    if (state.uri.path != AppRoutes.createRoom) {
      _rematch = null;
      return AppRoutes.isPlayPath(state.uri.path);
    }
    if (state.extra is RematchSeed) _rematch = location;
    return _rematch == location;
  }
}

/// Tells the router to check again when the version gate changes, but not
/// during a game: the check would also run the game pages' own redirects, and
/// one of them sends a finished room home before its results are shown. The
/// next page the player opens is checked anyway.
class VersionRefresh extends ChangeNotifier {
  VersionRefresh(this._version, this._gate) {
    _version.addListener(_onChange);
  }

  final AppVersionService _version;
  final GateRedirect _gate;

  /// Set once the router exists: the two need each other.
  GoRouter? router;

  void _onChange() {
    final pages = router?.routerDelegate.currentConfiguration.matches ?? [];
    final playing =
        _gate.inRematch ||
        pages.any((page) => AppRoutes.isPlayPath(page.matchedLocation));
    if (!playing) notifyListeners();
  }

  @override
  void dispose() {
    _version.removeListener(_onChange);
    super.dispose();
  }
}
