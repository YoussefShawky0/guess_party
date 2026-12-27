import 'package:go_router/go_router.dart';
import 'package:guess_party/core/di/injection_container.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/core/services/terms_service.dart';
import 'package:guess_party/core/services/usage_consent_service.dart';
import 'package:guess_party/features/home/domain/repositories/home_repository.dart';
import 'package:guess_party/features/terms/presentation/views/rules_view.dart';
import 'package:guess_party/features/terms/presentation/views/terms_view.dart';

List<RouteBase> termsRoutes() => [
  GoRoute(
    path: AppRoutes.terms,
    builder: (context, state) => TermsView(
      terms: sl<TermsService>(),
      usageConsent: sl<UsageConsentService>(),
      session: sl<AuthSessionService>(),
      homeRepository: sl<HomeRepository>(),
    ),
  ),
  GoRoute(
    path: AppRoutes.rules,
    builder: (context, state) => const RulesView(),
  ),
];
