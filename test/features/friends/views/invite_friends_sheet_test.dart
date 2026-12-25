import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/friends/presentation/cubit/invite_friends_cubit.dart';
import 'package:guess_party/features/friends/presentation/views/widgets/invite_friends_sheet.dart';
import 'package:guess_party/features/room/domain/entities/room.dart';
import 'package:guess_party/features/room/domain/repositories/room_repository.dart';
import 'package:guess_party/features/room/presentation/cubit/room_cubit.dart';
import 'package:guess_party/features/room/presentation/views/waiting_room_view.dart';

import '../../../helpers/game_ui_helpers.dart';
import 'friends_view_fakes.dart';

class _RoomRepository implements RoomRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestRoomCubit extends RoomCubit {
  _TestRoomCubit() : super(repository: _RoomRepository());

  void setRoom(RoomState state) => emit(state);

  @override
  Future<void> setPlayerStatus({
    required String playerId,
    required bool isOnline,
  }) async {}

  @override
  Future<void> cleanUpStalePlayers({
    required String roomId,
    required int staleSeconds,
  }) async {}
}

Room _room({String gameMode = 'online'}) => Room(
  id: 'room-1',
  hostId: 'u1',
  category: 'movies',
  maxRounds: 3,
  currentRound: 0,
  roomCode: '123456',
  status: 'waiting',
  usedCharacterIds: const [],
  maxPlayers: 6,
  roundDuration: 60,
  gameMode: gameMode,
);

// Row ids and account ids differ on purpose.
Player _member(int n, {bool online = true}) => Player(
  id: 'row-$n',
  roomId: 'room-1',
  userId: 'u$n',
  username: 'Member $n',
  score: 0,
  isHost: n == 1,
  isOnline: online,
);

class _Harness {
  _Harness(this.room);

  final _TestRoomCubit room;
  FakeInviteFriendsCubit? invite;
  int built = 0;

  InviteFriendsCubit create() {
    built++;
    return invite ??= FakeInviteFriendsCubit();
  }
}

Future<_Harness> _pump(
  WidgetTester tester, {
  String gameMode = 'online',
  List<Player>? players,
  bool withFactory = true,
  FakeInviteFriendsCubit? invite,
  Locale locale = const Locale('en'),
  double textScale = 1,
  Size size = const Size(800, 1600),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final roomCubit = _TestRoomCubit();
  addTearDown(roomCubit.close);
  final harness = _Harness(roomCubit)..invite = invite;

  await tester.pumpWidget(
    gameTestApp(
      locale: locale,
      textScale: textScale,
      home: BlocProvider<RoomCubit>.value(
        value: roomCubit,
        child: WaitingRoomView(
          roomId: 'room-1',
          currentUserIdResolver: () => 'u1',
          playersListBuilder: (_) => const SizedBox.shrink(),
          createInviteFriendsCubit: withFactory ? harness.create : null,
        ),
      ),
    ),
  );
  roomCubit.setRoom(
    RoomDetailsLoaded(
      _room(gameMode: gameMode),
      players: players ?? [_member(1), _member(2)],
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  return harness;
}

Future<void> _openSheet(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('waiting-room-invite-friends')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

InviteFriendsState _loaded({Set<String> invited = const {}}) =>
    InviteFriendsState(
      friends: [
        person('u3', 'Layla'),
        person('u4', 'Omar'),
        person('u2', 'Member Two'),
      ],
      invitedUserIds: invited,
    );

void main() {
  setUpAll(loadGameFonts);

  group('the button', () {
    testWidgets('shows in an Online room', (tester) async {
      await _pump(tester);
      expect(
        find.byKey(const Key('waiting-room-invite-friends')),
        findsOneWidget,
      );
      expect(find.text('Invite a friend'), findsOneWidget);
    });

    testWidgets('never shows in a Shared-Device room', (tester) async {
      final h = await _pump(tester, gameMode: 'local');
      expect(
        find.byKey(const Key('waiting-room-invite-friends')),
        findsNothing,
      );
      expect(h.built, 0);
    });

    testWidgets('is absent without the factory', (tester) async {
      await _pump(tester, withFactory: false);
      expect(
        find.byKey(const Key('waiting-room-invite-friends')),
        findsNothing,
      );
    });

    testWidgets('any member can use it, not only the host', (tester) async {
      // currentUserIdResolver is u1 (host); make u1 a plain member.
      await _pump(
        tester,
        players: [
          Player(
            id: 'row-9',
            roomId: 'room-1',
            userId: 'u9',
            username: 'Host',
            score: 0,
            isHost: true,
          ),
          Player(
            id: 'row-1',
            roomId: 'room-1',
            userId: 'u1',
            username: 'Me',
            score: 0,
            isHost: false,
          ),
        ],
      );
      expect(
        find.byKey(const Key('waiting-room-invite-friends')),
        findsOneWidget,
      );
    });
  });

  group('the sheet', () {
    testWidgets('loading shows a spinner', (tester) async {
      final invite = FakeInviteFriendsCubit(
        initial: const InviteFriendsState(isLoading: true),
      );
      await _pump(tester, invite: invite);
      await _openSheet(tester);

      expect(find.byKey(const Key('invite-friends-loading')), findsOneWidget);
    });

    testWidgets('starts the load when opened', (tester) async {
      final invite = FakeInviteFriendsCubit()..stateOnLoad = _loaded();
      await _pump(tester, invite: invite);
      await _openSheet(tester);

      expect(invite.loads, 1);
      expect(find.text('Layla'), findsOneWidget);
    });

    testWidgets('an error offers a retry', (tester) async {
      final invite = FakeInviteFriendsCubit(
        initial: const InviteFriendsState(loadError: AppErrorCode.network),
      );
      await _pump(tester, invite: invite);
      await _openSheet(tester);

      expect(find.byKey(const Key('invite-friends-error')), findsOneWidget);
      expect(find.textContaining('network'), findsNothing);

      // Opening after a failure already tried once; Retry tries again.
      final before = invite.loads;
      invite.stateOnLoad = _loaded();
      await tester.tap(find.byKey(const Key('invite-friends-retry')));
      await tester.pump();

      expect(invite.loads, before + 1);
      expect(find.text('Layla'), findsOneWidget);
    });

    testWidgets('no friends yet points to the friend code', (tester) async {
      final invite = FakeInviteFriendsCubit(
        initial: const InviteFriendsState(friends: []),
      );
      await _pump(tester, invite: invite);
      await _openSheet(tester);

      expect(find.byKey(const Key('invite-friends-empty')), findsOneWidget);
      expect(find.textContaining('friend code'), findsOneWidget);
    });

    testWidgets('lists friends with Invite and Invited', (tester) async {
      final invite = FakeInviteFriendsCubit(
        initial: _loaded(invited: const {'u4'}),
      );
      await _pump(tester, invite: invite);
      await _openSheet(tester);

      expect(find.text('Layla'), findsOneWidget);
      expect(find.text('Omar'), findsOneWidget);
      expect(find.text('Invite'), findsOneWidget);
      expect(find.text('Invited'), findsOneWidget);
      final invited = find.byKey(const Key('invite-button-u4'));
      expect(
        find.descendant(of: invited, matching: find.text('Invited')),
        findsOneWidget,
      );
    });

    testWidgets('hides friends who are already online in the room', (
      tester,
    ) async {
      // u2 is online in the room (matched by account id, not row id).
      final invite = FakeInviteFriendsCubit(initial: _loaded());
      await _pump(tester, invite: invite);
      await _openSheet(tester);

      expect(find.text('Member Two'), findsNothing);
      expect(find.text('Layla'), findsOneWidget);
    });

    testWidgets('shows a friend who is in the room but offline', (
      tester,
    ) async {
      final invite = FakeInviteFriendsCubit(initial: _loaded());
      await _pump(
        tester,
        invite: invite,
        players: [_member(1), _member(2, online: false)],
      );
      await _openSheet(tester);

      expect(find.text('Member Two'), findsOneWidget);
    });

    testWidgets('says so when every friend is already here', (tester) async {
      final invite = FakeInviteFriendsCubit(
        initial: InviteFriendsState(friends: [person('u2', 'Member Two')]),
      );
      await _pump(tester, invite: invite);
      await _openSheet(tester);

      expect(find.byKey(const Key('invite-friends-all-here')), findsOneWidget);
    });

    testWidgets('the list follows people joining while it is open', (
      tester,
    ) async {
      final invite = FakeInviteFriendsCubit(initial: _loaded());
      final h = await _pump(tester, invite: invite);
      await _openSheet(tester);
      expect(find.text('Layla'), findsOneWidget);

      h.room.setRoom(
        RoomDetailsLoaded(
          _room(),
          players: [_member(1), _member(2), _member(3)],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Layla'), findsNothing);
    });

    testWidgets('Invite calls the cubit and turns into Invited', (
      tester,
    ) async {
      final invite = FakeInviteFriendsCubit(initial: _loaded());
      await _pump(tester, invite: invite);
      await _openSheet(tester);

      await tester.tap(find.byKey(const Key('invite-button-u3')));
      await tester.pump();

      expect(invite.invited, ['u3']);
      expect(
        find.descendant(
          of: find.byKey(const Key('invite-button-u3')),
          matching: find.text('Invited'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('an invite failure shows inside the sheet', (tester) async {
      final invite = FakeInviteFriendsCubit(initial: _loaded())
        ..inviteResult = AppErrorCode.roomFull;
      await _pump(tester, invite: invite);
      await _openSheet(tester);

      await tester.tap(find.byKey(const Key('invite-button-u3')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        find.descendant(
          of: find.byType(InviteFriendsSheet),
          matching: find.byKey(const Key('invite-friends-action-error')),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('ROOM_FULL'), findsNothing);
    });

    testWidgets('invited marks survive closing and reopening the sheet', (
      tester,
    ) async {
      final invite = FakeInviteFriendsCubit(initial: _loaded());
      final h = await _pump(tester, invite: invite);
      await _openSheet(tester);
      await tester.tap(find.byKey(const Key('invite-button-u3')));
      await tester.pump();

      // Close with a tap on the barrier, then open again.
      await tester.tapAt(const Offset(10, 10));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('invite-button-u3')), findsNothing);

      await _openSheet(tester);

      expect(h.built, 1, reason: 'one cubit per waiting-room visit');
      expect(invite.loads, 2, reason: 'each opening refreshes the list');
      expect(
        find.descendant(
          of: find.byKey(const Key('invite-button-u3')),
          matching: find.text('Invited'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('the cubit is closed when the waiting room goes away', (
      tester,
    ) async {
      final invite = FakeInviteFriendsCubit(initial: _loaded());
      await _pump(tester, invite: invite);
      await _openSheet(tester);
      await tester.tapAt(const Offset(10, 10));
      await tester.pump(const Duration(milliseconds: 400));
      expect(invite.closed, isFalse);

      await tester.pumpWidget(const SizedBox());
      expect(invite.closed, isTrue);
    });
  });

  testWidgets('Arabic: the sheet is RTL with Arabic words', (tester) async {
    final invite = FakeInviteFriendsCubit(
      initial: _loaded(invited: const {'u4'}),
    );
    await _pump(tester, invite: invite, locale: const Locale('ar'));
    expect(find.text('ادعي صاحب'), findsOneWidget);
    await _openSheet(tester);

    expect(find.text('اعزم'), findsOneWidget);
    expect(find.text('اتعزم'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('Layla'))),
      TextDirection.rtl,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('long names fit 320 px wide at 1.3 text scale', (tester) async {
    final invite = FakeInviteFriendsCubit(
      initial: InviteFriendsState(
        friends: [
          person('u3', 'A friend with a really long name that must be cut'),
          person('u4', 'Another friend with an equally long display name'),
        ],
        invitedUserIds: const {'u4'},
      ),
    );
    await _pump(
      tester,
      invite: invite,
      textScale: 1.3,
      size: const Size(320, 900),
    );
    expect(tester.takeException(), isNull);

    await _openSheet(tester);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('invite-button-u3')), findsOneWidget);
  });
}
