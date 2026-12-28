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
    if (AppRoutes.isPlayPath(state.uri.path)) return true;
    if (state.uri.path != AppRoutes.createRoom) {
      _rematch = null;
      return false;
    }
    if (state.extra is RematchSeed) _rematch = location;
    return _rematch == location;
  }
}
