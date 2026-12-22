import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/services/room_query_service.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/room/domain/repositories/room_repository.dart';
import 'package:guess_party/features/room/presentation/cubit/room_cubit.dart';
import 'package:guess_party/features/room/presentation/views/create_room_view.dart';
import 'package:guess_party/l10n/app_localizations.dart';

class _FailingQuery implements RoomQueryService {
  @override
  Future<String?> getRoomStatus(String roomId) async => null;

  @override
  Future<Map<String, String>> getActiveCategories() async =>
      throw Exception('down');
}

class _FakeRepo implements RoomRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('the load error waits for Retry but leaves with the screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final cubit = RoomCubit(repository: _FakeRepo());
    addTearDown(cubit.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: const Scaffold(body: Text('home')),
        routes: {
          '/create': (_) => BlocProvider<RoomCubit>.value(
            value: cubit,
            child: CreateRoomView(
              username: 'Sam',
              roomQueryService: _FailingQuery(),
            ),
          ),
        },
      ),
    );
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.pushNamed('/create');
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 20));
    expect(find.byType(SnackBar), findsOneWidget);

    navigator.pop();
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
