import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/shared/design/crew_scene_art.dart';
import 'package:guess_party/shared/presentation/views/splash_screen.dart';

void main() {
  for (final (userId, path, destination) in [
    (null, AppRoutes.auth, 'Auth destination'),
    ('user', AppRoutes.home, 'Home destination'),
  ]) {
    testWidgets('routes to $path after the first frame', (tester) async {
      final router = _buildRouter(_FakeAuthSessionService(userId: userId));
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));

      final splash = find.byType(SplashScreen);
      expect(splash, findsOneWidget);
      final background = find.descendant(
        of: splash,
        matching: find.byType(ColoredBox),
      );
      expect(
        tester.widget<ColoredBox>(background).color,
        CrewSceneColors.nightSky,
      );
      expect(router.routeInformationProvider.value.uri.path, path);

      await tester.pump();
      await tester.pump();
      expect(find.text(destination), findsOneWidget);
    });
  }

  testWidgets('stays where it is when the rules gate decides', (tester) async {
    final router = _buildRouter(
      const _FakeAuthSessionService(userId: 'user'),
      gateDecides: true,
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pump();
    await tester.pump();

    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('Home destination'), findsNothing);
    expect(router.routeInformationProvider.value.uri.path, AppRoutes.splash);
  });
}

GoRouter _buildRouter(AuthSessionService session, {bool gateDecides = false}) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) =>
            SplashScreen(session: session, gateDecides: gateDecides),
      ),
      GoRoute(
        path: AppRoutes.auth,
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('Auth destination'))),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('Home destination'))),
      ),
    ],
  );
}

class _FakeAuthSessionService implements AuthSessionService {
  const _FakeAuthSessionService({required this.userId});

  final String? userId;

  @override
  String? get currentUserId => userId;

  @override
  String get currentUsername => 'Tester';

  @override
  String? get currentEmail => null;

  @override
  bool get isAnonymous => userId == null;

  @override
  bool get isLegacyAccount => false;
  @override
  bool get needsPassword => false;

  @override
  bool get isEmailVerified => false;

  @override
  bool get hasPasswordRecoverySession => false;

  @override
  Stream<String?> get userIdChanges => const Stream<String?>.empty();

  @override
  Stream<AuthLifecycleEvent> get lifecycleEvents =>
      const Stream<AuthLifecycleEvent>.empty();

  @override
  Future<void> signOut() async {}

  @override
  void consumePasswordRecoverySession() {}
}
