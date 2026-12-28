import 'package:go_router/go_router.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/terms_service.dart';

/// The rules gate, step 3 of GateRedirect. The wanted place travels in `from`,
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
      return leaving ? safeTarget(from) : null;
    case TermsStatus.checking:
      return path == AppRoutes.splash
          ? null
          : gateVia(AppRoutes.splash, wanted);
    case TermsStatus.needed:
      if (path == AppRoutes.terms) return null;
      if (path == AppRoutes.splash && from == null) return null;
      return gateVia(AppRoutes.terms, wanted);
  }
}

String gateVia(String page, String? wanted) {
  final target = wanted == null ? null : safeTarget(wanted);
  return Uri(
    path: page,
    queryParameters: target == null || target == AppRoutes.splash
        ? null
        : {'from': target},
  ).toString();
}

/// Only an app location may be the target, and never a gate page (the rules
/// gate, the update gate), which could loop.
String safeTarget(String? from) {
  if (from == null || !from.startsWith('/') || from.startsWith('//')) {
    return AppRoutes.splash;
  }
  final path = Uri.tryParse(from)?.path;
  return path == null ||
          path == AppRoutes.terms ||
          path == AppRoutes.updateRequired
      ? AppRoutes.splash
      : from;
}
