import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:guess_party/features/auth/presentation/cubit/auth_state.dart';
import 'package:guess_party/l10n/app_localizations.dart';

/// Records what the page asks of the cubit. A call goes to [AuthLoading] like
/// the real cubit and stays there until the test emits something else.
class FakeAuthCubit extends Cubit<AuthState> implements AuthCubit {
  FakeAuthCubit() : super(AuthInitial());

  final signIns = <({String identifier, String password})>[];
  final signUps = <({String email, String name, String password})>[];
  final legacySignIns = <({String identifier, String password})>[];
  final resets = <String>[];
  final recovered = <String>[];

  @override
  Future<void> signInWithPassword(String identifier, String password) async {
    signIns.add((identifier: identifier, password: password));
    emit(AuthLoading());
  }

  @override
  Future<void> signUp(String email, String displayName, String password) async {
    signUps.add((email: email, name: displayName, password: password));
    emit(AuthLoading());
  }

  @override
  Future<void> signInLegacyWithPassword(
    String identifier,
    String password,
  ) async {
    legacySignIns.add((identifier: identifier, password: password));
    emit(AuthLoading());
  }

  @override
  Future<void> requestPasswordReset(String email) async => resets.add(email);

  @override
  Future<void> updateRecoveredPassword(String password) async {
    recovered.add(password);
    emit(AuthLoading());
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeRecoverySession implements AuthSessionService {
  FakeRecoverySession({required this.hasPasswordRecoverySession});

  @override
  final bool hasPasswordRecoverySession;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Shows [page] at `/page` with the cubit above it. `/home`, `/login` and
/// `/auth` are marker pages, so a test can see where the page sent the user.
/// [settle] false is for a page showing a spinner. [canPop] pushes the page from `/auth` so the back button has somewhere to go.
Future<void> pumpAuthPage(
  WidgetTester tester, {
  required Widget page,
  required FakeAuthCubit cubit,
  Locale locale = const Locale('en'),
  bool dark = true,
  Size size = const Size(360, 790),
  double textScale = 1,
  double keyboard = 0,
  bool canPop = false,
  bool settle = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
  addTearDown(tester.view.reset);
  addTearDown(cubit.close);

  Widget marker(String name) => Scaffold(body: Text(name));
  final router = GoRouter(
    initialLocation: canPop ? '/auth' : '/page',
    routes: [
      GoRoute(path: '/auth', builder: (_, _) => marker('auth-page')),
      GoRoute(path: '/login', builder: (_, _) => marker('login-page')),
      GoRoute(path: '/home', builder: (_, _) => marker('home-page')),
      GoRoute(
        path: '/page',
        builder: (_, _) =>
            BlocProvider<AuthCubit>.value(value: cubit, child: page),
      ),
    ],
  );
  addTearDown(router.dispose);
  if (canPop) unawaited(router.push('/page'));
  await tester.pumpWidget(
    MaterialApp.router(
      routerConfig: router,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
    ),
  );
  // A spinner never settles.
  await (settle ? tester.pumpAndSettle() : tester.pump());
}
