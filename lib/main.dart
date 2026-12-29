import 'dart:async';
import 'dart:ui';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/network/timeout_http_client.dart';
import 'package:guess_party/core/router/app_router.dart';
import 'package:guess_party/core/router/session_end_redirect.dart';
import 'package:http/http.dart' as http;
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/core/theme/theme_cubit.dart';
import 'package:guess_party/features/rewards/presentation/cubit/rewards_cubit.dart';
import 'package:guess_party/features/season/presentation/cubit/season_cubit.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/app_config.dart';
import 'core/data/usage_data_controller.dart';
import 'core/di/injection_container.dart' as di;
import 'core/localization/locale_cubit.dart';
import 'core/router/app_routes.dart';
import 'core/services/app_version_service.dart';
import 'core/services/auth_link.dart';
import 'core/utils/after_next_frame.dart';
import 'core/services/auth_navigation_coordinator.dart';
import 'core/services/auth_session_service.dart';
import 'core/services/avatar_trial_service.dart';
import 'core/services/game_feedback.dart';
import 'core/services/interstitial_ad_service.dart';
import 'core/services/store_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  late final AppConfig config;
  try {
    config = AppConfig.fromCompileTime();
  } on AppConfigException catch (error) {
    runApp(BootstrapErrorApp(message: error.message));
    return;
  }

  await Supabase.initialize(
    url: config.supabaseUrl,
    publishableKey: config.supabasePublishableKey,
    // The app's own handler (AuthLinkHandler) decides which links sign in.
    authOptions: const FlutterAuthClientOptions(detectSessionInUri: false),
    httpClient: TimeoutHttpClient(http.Client()),
  );

  await di.init(config: config);
  unawaited(di.sl<StoreService>().initialize());

  // Sentry runs only while the player agrees; until then these handlers
  // only print to the console.
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    if (Sentry.isEnabled) {
      Sentry.captureException(details.exception, stackTrace: details.stack);
    }
  };

  PlatformDispatcher.instance.onError = (error, stackTrace) {
    if (Sentry.isEnabled) {
      Sentry.captureException(error, stackTrace: stackTrace);
    }
    return false;
  };

  await runZonedGuarded(
    () async {
      runApp(const GuessParty());
      // Never awaited: the app must not wait for Firebase or Sentry.
      unawaited(di.sl<UsageDataController>().start());
    },
    (error, stackTrace) {
      if (kDebugMode) debugPrint('Uncaught error: $error\n$stackTrace');
      if (Sentry.isEnabled) {
        Sentry.captureException(error, stackTrace: stackTrace);
      }
    },
  );
}

class BootstrapErrorApp extends StatelessWidget {
  const BootstrapErrorApp({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.settings_suggest_outlined, size: 56),
                  const SizedBox(height: 16),
                  Text(
                    context.l10n.bootstrapErrorTitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Text(message, textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GuessParty extends StatefulWidget {
  const GuessParty({super.key});

  @override
  State<GuessParty> createState() => _GuessPartyState();
}

class _GuessPartyState extends State<GuessParty> {
  late final AuthNavigationCoordinator _authNavigationCoordinator;
  late final AuthLinkHandler _authLinks;
  late final SessionEndRedirect _sessionEnd;
  late final AppLifecycleListener _rewardsLifecycle;

  @override
  void initState() {
    super.initState();
    _sessionEnd = SessionEndRedirect(
      location: AppRouter.router.routerDelegate,
      atSharedTable: () {
        final page = AppRouter.router.routerDelegate.currentConfiguration;
        return isSharedDeviceTable(page.uri, page.extra);
      },
      goToSignIn: () => _navigateAfterFrame(
        '${AppRoutes.auth}?reason=session-ended',
        // Somebody may have signed in while this waited for the frame.
        unless: _hasSession,
      ),
      hasSession: _hasSession,
    );
    _authNavigationCoordinator = AuthNavigationCoordinator(
      sessionService: di.sl<AuthSessionService>(),
      onSignedOut: _sessionEnd.sessionEnded,
      onSignedIn: _sessionEnd.sessionStarted,
      onIntentionalSignedOut: () => _navigateAfterFrame(AppRoutes.auth),
      onPasswordRecovery: () => _navigateAfterFrame(AppRoutes.resetPassword),
    )..start();
    // After the coordinator: a recovery link must find it listening. The link
    // that started the app also comes through this stream.
    _authLinks = AuthLinkHandler(
      links: AppLinks().uriLinkStream,
      exchange: (code) =>
          Supabase.instance.client.auth.exchangeCodeForSession(code),
      onError: _showAuthLinkError,
    )..start();
    _rewardsLifecycle = AppLifecycleListener(
      onResume: () {
        unawaited(di.sl<RewardsCubit>().refresh());
        di.sl<SeasonCubit>().onResume();
        di.sl<AppVersionService>().onResume();
      },
    );
    // The consent form needs an attached Activity, so start after first frame.
    afterNextFrame(() {
      unawaited(di.sl<InterstitialAdService>().initialize());
      unawaited(di.sl<AvatarTrialService>().initialize());
    });
  }

  bool _hasSession() => di.sl<AuthSessionService>().currentUserId != null;

  void _navigateAfterFrame(String location, {bool Function()? unless}) {
    afterNextFrame(() {
      if (mounted && unless?.call() != true) AppRouter.router.go(location);
    });
  }

  void _showAuthLinkError() {
    // After a frame: a link that starts the app comes before the first page.
    afterNextFrame(() {
      final context =
          AppRouter.router.routerDelegate.navigatorKey.currentContext;
      if (!mounted || context == null) return;
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(SnackBar(content: Text(context.l10n.authLinkFailed)));
    });
  }

  @override
  void dispose() {
    unawaited(_authLinks.close());
    _sessionEnd.dispose();
    _rewardsLifecycle.dispose();
    unawaited(_authNavigationCoordinator.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<GameFeedback>.value(
      value: di.sl<GameFeedback>(),
      child: MultiBlocProvider(
        providers: [
          BlocProvider.value(value: di.sl<ThemeCubit>()),
          BlocProvider.value(value: di.sl<RewardsCubit>()),
          BlocProvider.value(value: di.sl<SeasonCubit>()),
        ],
        child: BlocBuilder<ThemeCubit, ThemeMode>(
          builder: (context, themeMode) {
            return BlocBuilder<LocaleCubit, Locale?>(
              bloc: di.sl<LocaleCubit>(),
              builder: (context, locale) => MaterialApp.router(
                locale: locale,
                onGenerateTitle: (context) => context.l10n.appName,
                theme: AppTheme.lightTheme,
                darkTheme: AppTheme.darkTheme,
                themeMode: themeMode,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                routerConfig: AppRouter.router,
                debugShowCheckedModeBanner: false,
                // Pages without an AppBar still need readable status bar icons.
                // A page with a coloured stage sets its own.
                builder: (context, child) =>
                    AnnotatedRegion<SystemUiOverlayStyle>(
                      value: AppTheme.systemBars(Theme.of(context)),
                      child: child!,
                    ),
              ),
            );
          },
        ),
      ),
    );
  }
}
