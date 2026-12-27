import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/di/injection_container.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:guess_party/features/auth/presentation/views/account_upgrade_view.dart';
import 'package:guess_party/features/auth/presentation/views/auth_view.dart';
import 'package:guess_party/features/auth/presentation/views/login_view.dart';
import 'package:guess_party/features/auth/presentation/views/reset_password_view.dart';
import 'package:guess_party/features/home/domain/repositories/home_repository.dart';
import 'package:guess_party/shared/presentation/views/splash_screen.dart';

List<RouteBase> authRoutes() => [
  //splash screen
  GoRoute(
    path: AppRoutes.splash,
    builder: (context, state) => SplashScreen(
      session: sl<AuthSessionService>(),
      gateDecides: state.uri.queryParameters.containsKey('from'),
    ),
  ),
  //auth flow
  GoRoute(
    path: AppRoutes.auth,
    builder: (context, state) => BlocProvider(
      create: (_) => sl<AuthCubit>(),
      child: AuthView(
        sessionEnded: state.uri.queryParameters['reason'] == 'session-ended',
      ),
    ),
  ),
  GoRoute(
    path: AppRoutes.login,
    builder: (context, state) =>
        BlocProvider(create: (_) => sl<AuthCubit>(), child: const LoginView()),
  ),
  GoRoute(
    path: AppRoutes.resetPassword,
    builder: (context, state) => BlocProvider(
      create: (_) => sl<AuthCubit>(),
      child: ResetPasswordView(session: sl<AuthSessionService>()),
    ),
  ),
  GoRoute(
    path: AppRoutes.accountUpgrade,
    builder: (context, state) => BlocProvider(
      create: (_) => sl<AuthCubit>(),
      child: AccountUpgradeView(
        session: sl<AuthSessionService>(),
        // Only for the hero avatar: a failure keeps the default one.
        loadAvatarId: () async {
          final result = await sl<HomeRepository>().getCurrentUser();
          return result.fold((_) => null, (user) => user.avatarId);
        },
      ),
    ),
  ),
];
