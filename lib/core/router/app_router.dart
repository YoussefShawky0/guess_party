import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/router/auth_routes.dart';
import 'package:guess_party/core/router/game_routes.dart';
import 'package:guess_party/core/router/room_routes.dart';
import 'package:guess_party/core/router/route_message_page.dart';
import 'package:guess_party/core/router/shell_routes.dart';
import 'package:guess_party/core/router/social_routes.dart';
import 'package:guess_party/features/home/presentation/shell/shell_tab.dart';
import 'package:guess_party/l10n/l10n.dart';

class AppRouter {
  static final GoRouter router = create();

  static GoRouter create({String? initialLocation}) =>
      _buildRouter(ShellPageObserver(), initialLocation);

  static GoRouter _buildRouter(
    ShellPageObserver pages,
    String? initialLocation,
  ) => GoRouter(
    initialLocation: initialLocation,
    observers: [pages],
    debugLogDiagnostics: kDebugMode,
    errorBuilder: (context, state) => RouteMessagePage(
      title: context.l10n.pageNotFound,
      detail: context.l10n.routeLabel(state.uri.toString()),
    ),
    routes: [
      ...authRoutes(),
      ...shellRoutes(pages),
      ...socialRoutes(),
      ...roomRoutes(),
      ...gameRoutes(),
    ],
  );
}
