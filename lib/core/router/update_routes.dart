import 'package:go_router/go_router.dart';
import 'package:guess_party/core/config/app_config.dart';
import 'package:guess_party/core/di/injection_container.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/router/update_required_view.dart';
import 'package:guess_party/core/services/app_version_service.dart';
import 'package:guess_party/core/services/update_service.dart';

List<RouteBase> updateRoutes() => [
  GoRoute(
    path: AppRoutes.updateRequired,
    builder: (context, state) {
      final config = sl<AppConfig>();
      final version = sl<AppVersionService>();
      return UpdateRequiredView(
        storeUpdate: UpdateService.isSupported(config),
        onUpdate: () => UpdateService.performImmediateUpdate(config),
        onRetry: () async =>
            await version.check() ? version.updateRequired : null,
      );
    },
  ),
];
