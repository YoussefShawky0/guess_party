import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/di/injection_container.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/router/game_routes.dart';
import 'package:guess_party/core/services/room_query_service.dart';

void main() {
  for (final status in [null, 'finished']) {
    for (final entry in [
      AppRoutes.roomLocalGame('old'),
      AppRoutes.roomGame('old'),
    ]) {
      testWidgets('closed room route $entry with status $status goes home', (
        tester,
      ) async {
        final query = _ClosedRoom(status);
        sl.registerSingleton<RoomQueryService>(query);
        addTearDown(() async => sl.unregister<RoomQueryService>());
        final router = GoRouter(
          initialLocation: entry,
          routes: [
            ...gameRoutes(),
            GoRoute(
              path: AppRoutes.home,
              builder: (_, _) => const Scaffold(body: Text('Home marker')),
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(query.lookups, ['old']);
        expect(find.text('Home marker'), findsOneWidget);
      });
    }
  }
}

class _ClosedRoom implements RoomQueryService {
  _ClosedRoom(this.status);

  final String? status;
  final lookups = <String>[];

  @override
  Future<String?> getRoomStatus(String roomId) async {
    lookups.add(roomId);
    return status;
  }

  @override
  Future<List<RoomCategory>> getActiveCategories() async => const [];
}
