import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/constants/game_constants.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/features/room/presentation/views/widgets/category_catalog.dart';
import 'package:guess_party/features/room/presentation/views/widgets/create_room_form.dart';

import 'create_room_test_support.dart';

CreateRoomForm buildForm(FakeQuery query, {FakeSetupStore? store}) {
  return CreateRoomForm(
    roomQueryService: query,
    setupStore: store ?? FakeSetupStore(),
    pickSurprise: FakeSurprise().call,
  );
}

void main() {
  test('a late category answer after dispose is dropped', () async {
    final gate = Completer<Map<String, String>>();
    final form = buildForm(FakeQuery(() => gate.future));
    var notified = 0;
    form.addListener(() => notified++);

    final pending = form.loadCategories();
    form.dispose();
    gate.complete(serverCategories);

    expect(await pending, isNull);
    expect(notified, 0);
    expect(form.categoriesStatus, CategoriesStatus.loading);
  });

  test('a failed load reports why and keeps it until one works', () async {
    var fail = true;
    final form = buildForm(
      FakeQuery(() async {
        if (fail) throw StateError('offline');
        return serverCategories;
      }),
    );
    addTearDown(form.dispose);

    expect(await form.loadCategories(), isA<AppErrorCode>());
    expect(form.categoriesStatus, CategoriesStatus.failed);
    expect(form.categoriesFailure, isNotNull);

    fail = false;
    expect(await form.loadCategories(), isNull);
    expect(form.categoriesStatus, CategoriesStatus.ready);
    expect(form.categoriesFailure, isNull);
  });

  test(
    'surprise stays the same on a retry and is dropped on success',
    () async {
      final surprise = FakeSurprise();
      final form = CreateRoomForm(
        roomQueryService: FakeQuery(),
        setupStore: FakeSetupStore(),
        pickSurprise: surprise.call,
      );
      addTearDown(form.dispose);
      expect(form.submit(names: const [], avatarIds: const []), isNull);
      await form.loadCategories();

      final first = form.submit(names: const [], avatarIds: const []);
      final retry = form.submit(names: const [], avatarIds: const []);
      expect(retry!.playedCategory, first!.playedCategory);
      expect(surprise.calls, 1);

      expect(form.roomCreated(), GameConstants.gameModeOnline);
      form.submit(names: const [], avatarIds: const []);
      expect(surprise.calls, 2);
    },
  );

  test('the mode sent wins over the mode selected by now', () async {
    final form = buildForm(FakeQuery());
    addTearDown(form.dispose);
    await form.loadCategories();

    form.setMode(GameConstants.gameModeLocal);
    final submission = form.submit(
      names: const ['Ann', 'Bob', 'Cy', 'Di'],
      avatarIds: const ['a', 'b', 'c', 'd'],
    );
    expect(submission!.group!.names, hasLength(4));
    form.setMode(GameConstants.gameModeOnline);

    expect(form.roomCreated(), GameConstants.gameModeLocal);
  });
}
