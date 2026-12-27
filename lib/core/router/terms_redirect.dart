import 'package:go_router/go_router.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/terms_service.dart';

/// The one gate in front of every page. The wanted place travels in `from`,
/// with its query, so a room link survives the rules page and the splash.
///
/// Free: the reset-password page (a recovery session must work) and the full
/// rules. The splash is free too; it only waits while the server is asked.
String? termsRedirect(TermsService terms, GoRouterState state) {
  final path = state.uri.path;
  if (path == AppRoutes.resetPassword || path == AppRoutes.rules) return null;
  final from = state.uri.queryParameters['from'];
  final wanted = path == AppRoutes.splash || path == AppRoutes.terms
      ? from
      : state.uri.toString();

  switch (terms.status) {
    case TermsStatus.accepted:
      final leaving =
          path == AppRoutes.terms || (path == AppRoutes.splash && from != null);
      return leaving ? _safe(from) : null;
    case TermsStatus.checking:
      return path == AppRoutes.splash ? null : _via(AppRoutes.splash, wanted);
    case TermsStatus.needed:
      if (path == AppRoutes.terms) return null;
      if (path == AppRoutes.splash && from == null) return null;
      return _via(AppRoutes.terms, wanted);
  }
}

String _via(String page, String? wanted) => Uri(
  path: page,
  queryParameters: wanted == null ? null : {'from': wanted},
).toString();

/// Only an app location may be the target, and never the gate itself.
String _safe(String? from) {
  if (from == null || !from.startsWith('/') || from.startsWith('//')) {
    return AppRoutes.splash;
  }
  final path = Uri.tryParse(from)?.path;
  return path == null || path == AppRoutes.terms ? AppRoutes.splash : from;
}
