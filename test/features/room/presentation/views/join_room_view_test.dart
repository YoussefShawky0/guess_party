import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/shared/design/game_button.dart';
import '../../../../helpers/critical_layout.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/features/room/presentation/cubit/room_cubit.dart';
import 'package:guess_party/features/room/presentation/views/join_room_view.dart';

import '../../../../helpers/game_ui_helpers.dart';
import 'waiting_room_view_test.dart' show TestRoomCubit;

class JoinTestSession implements AuthSessionService {
  @override
  String get currentUsername => 'Sam';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class JoinTestCubit extends TestRoomCubit {
  final codes = <String>[];
  Completer<void>? _request;

  @override
  Future<void> joinRoom({
    required String roomCode,
    required String username,
  }) async {
    codes.add(roomCode);
    emitState(RoomLoading());
    _request = Completer<void>();
    await _request!.future;
    emitState(const RoomError(AppErrorCode.roomNotFound));
  }

  void rejectCode() => _request!.complete();
}

void main() {
  for (final (:size, :scale, :locale) in criticalLayouts) {
    testWidgets('critical layout $size at $scale in ${locale.languageCode}', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      final cubit = JoinTestCubit();
      addTearDown(cubit.close);
      await tester.pumpWidget(
        gameTestApp(
          locale: locale,
          textScale: scale,
          home: BlocProvider<RoomCubit>.value(
            value: cubit,
            child: JoinRoomView(session: JoinTestSession()),
          ),
        ),
      );
      await tester.pump();
      final labels = AppLocalizations.of(
        tester.element(find.byType(TextField)),
      );
      await expectReachableAction(
        tester,
        find.widgetWithText(GameButton, labels.joinCodeAction),
        size,
      );
    });
  }

  setUpAll(loadGameFonts);

  testWidgets('six digits submit once and a failed code can be corrected', (
    tester,
  ) async {
    final cubit = JoinTestCubit();
    addTearDown(cubit.close);
    await tester.pumpWidget(
      gameTestApp(
        home: BlocProvider<RoomCubit>.value(
          value: cubit,
          child: JoinRoomView(session: JoinTestSession()),
        ),
      ),
    );

    final field = find.byType(TextField);
    expect(field, findsOneWidget);
    await tester.enterText(field, '48190');
    await tester.pump();
    expect(find.text('1 digit left'), findsOneWidget);
    expect(cubit.codes, isEmpty);

    await tester.enterText(field, '481902');
    await tester.pump();
    expect(cubit.codes, ['481902']);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    cubit.rejectCode();
    await tester.pumpAndSettle();
    expect(
      find.text('Room not found. Check the code and try again.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Join the room'));
    await tester.pump();
    expect(cubit.codes, ['481902']);

    await tester.enterText(field, '481903');
    await tester.pump();
    expect(cubit.codes, ['481902', '481903']);
    expect(
      find.text('Room not found. Check the code and try again.'),
      findsNothing,
    );
    cubit.rejectCode();
    await tester.pumpAndSettle();
  });

  testWidgets('the clipboard is only read when the paste chip is tapped', (
    tester,
  ) async {
    final cubit = JoinTestCubit();
    addTearDown(cubit.close);
    final messenger = tester.binding.defaultBinaryMessenger;
    var reads = 0;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.getData') {
        reads++;
        return {'text': 'Room ٤٨١-902'};
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.pumpWidget(
      gameTestApp(
        home: BlocProvider<RoomCubit>.value(
          value: cubit,
          child: JoinRoomView(session: JoinTestSession()),
        ),
      ),
    );
    expect(reads, 0);
    expect(find.text('Invites from friends'), findsNothing);

    await tester.tap(find.text('Paste the code'));
    await tester.pump();
    expect(reads, 1);
    expect(cubit.codes, ['481902']);
    cubit.rejectCode();
    await tester.pumpAndSettle();
  });
}
