import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/di/injection_container.dart';
import 'package:guess_party/core/router/auth_routes.dart';
import 'package:guess_party/core/router/game_routes.dart';
import 'package:guess_party/core/router/room_routes.dart';
import 'package:guess_party/core/router/route_message_page.dart';
import 'package:guess_party/core/router/shell_routes.dart';
import 'package:guess_party/core/router/social_routes.dart';
import 'package:guess_party/core/router/gate_redirect.dart';
import 'package:guess_party/core/router/terms_routes.dart';
import 'package:guess_party/core/router/update_routes.dart';
import 'package:guess_party/core/services/app_version_service.dart';
import 'package:guess_party/core/services/terms_service.dart';
import 'package:guess_party/features/home/presentation/shell/shell_tab.dart';
import 'package:guess_party/l10n/l10n.dart';

class AppRouter {
  static final GoRouter router = create();

  /// [terms] defaults to the app's service: the gate that sends a player to
  /// the rules before anything else. [version] defaults to the app's service:
  /// the gate that sends a too-old app to the update page.
  static GoRouter create({
    String? initialLocation,
    TermsService? terms,
    AppVersionService? version,
  }) => _buildRouter(
    ShellPageObserver(),
    initialLocation,
    terms ?? sl(),
    version ?? sl(),
  );

  static GoRouter _buildRouter(
    ShellPageObserver pages,
    String? initialLocation,
    TermsService terms,
    AppVersionService version,
  ) {
    final gate = GateRedirect(version, terms);
    final refresh = VersionRefresh(version, gate);
    return refresh.router = GoRouter(
      initialLocation: initialLocation,
      refreshListenable: Listenable.merge([terms, refresh]),
      redirect: (context, state) => gate(state),
      observers: [pages],
      debugLogDiagnostics: kDebugMode,
      // The wanted location is never shown: a link could put any text in it.
      errorBuilder: (context, state) =>
          RouteMessagePage(title: context.l10n.pageNotFound),
      routes: [
        ...authRoutes(),
        ...termsRoutes(),
        ...updateRoutes(),
        ...shellRoutes(pages),
        ...socialRoutes(),
        ...roomRoutes(),
        ...gameRoutes(),
      ],
    );
  }
}
