import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/router/shell_routes.dart';

void main() {
  testWidgets('Home appears where it stands, it never slides in', (
    tester,
  ) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const SizedBox.expand()),
        GoRoute(
          path: '/home',
          pageBuilder: (_, state) => homeShellPage(
            key: state.pageKey,
            child: const SizedBox.expand(key: Key('room')),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    router.go('/home');
    await tester.pump();
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 40));
      expect(tester.getTopLeft(find.byKey(const Key('room'))), Offset.zero);
      expect(
        tester.getSize(find.byKey(const Key('room'))),
        tester.view.physicalSize / tester.view.devicePixelRatio,
      );
    }
    expect(tester.hasRunningAnimations, isFalse);
  });
}
