import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/di/injection_container.dart';
import 'package:guess_party/core/router/auth_routes.dart';
import 'package:guess_party/core/router/game_routes.dart';
import 'package:guess_party/core/router/room_routes.dart';
import 'package:guess_party/core/router/route_message_page.dart';
import 'package:guess_party/core/router/shell_routes.dart';
import 'package:guess_party/core/router/social_routes.dart';
import 'package:guess_party/core/router/terms_redirect.dart';
import 'package:guess_party/core/router/terms_routes.dart';
import 'package:guess_party/core/services/terms_service.dart';
import 'package:guess_party/features/home/presentation/shell/shell_tab.dart';
import 'package:guess_party/l10n/l10n.dart';

class AppRouter {
  static final GoRouter router = create();

  /// [terms] defaults to the app's service: the gate that sends a player to
  /// the rules before anything else.
  static GoRouter create({String? initialLocation, TermsService? terms}) =>
      _buildRouter(ShellPageObserver(), initialLocation, terms ?? sl());

  static GoRouter _buildRouter(
    ShellPageObserver pages,
    String? initialLocation,
    TermsService terms,
  ) => GoRouter(
    initialLocation: initialLocation,
    refreshListenable: terms,
    redirect: (context, state) => termsRedirect(terms, state),
    observers: [pages],
    debugLogDiagnostics: kDebugMode,
    errorBuilder: (context, state) => RouteMessagePage(
      title: context.l10n.pageNotFound,
      detail: context.l10n.routeLabel(state.uri.toString()),
    ),
    routes: [
      ...authRoutes(),
      ...termsRoutes(),
      ...shellRoutes(pages),
      ...socialRoutes(),
      ...roomRoutes(),
      ...gameRoutes(),
    ],
  );
}
