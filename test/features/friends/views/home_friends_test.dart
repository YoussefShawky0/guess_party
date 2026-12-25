import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/features/friends/domain/entities/friend_room_invite.dart';
import 'package:guess_party/features/friends/presentation/cubit/friend_invites_cubit.dart';
import 'package:guess_party/features/home/presentation/views/widgets/friend_invite_card.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/widgets/error_snackbar.dart';

import '../../../helpers/game_ui_helpers.dart';
import 'friends_view_fakes.dart';

FriendRoomInvite _invite(String id, String roomId, String name) =>
    FriendRoomInvite(
      id: id,
      roomId: roomId,
      inviter: person('inviter-$id', name),
      expiresIn: const Duration(minutes: 20),
    );

Future<void> _pumpInvite(
  WidgetTester tester, {
  required FriendInvitesCubit invites,
  Locale locale = const Locale('en'),
  double textScale = 1,
  Size size = const Size(800, 1600),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  addTearDown(invites.close);

  final router = testRouter(
    home: Scaffold(body: _InviteFixture(invites: invites)),
    pages: [AppRoutes.roomWaitingTemplate],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    routerApp(router, locale: locale, textScale: textScale),
  );
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

class _InviteFixture extends StatelessWidget {
  const _InviteFixture({required this.invites});

  final FriendInvitesCubit invites;

  Future<void> _join(BuildContext context, FriendRoomInvite invite) async {
    final result = await invites.accept(invite);
    if (!context.mounted) return;
    result.fold(
      (failure) => ErrorSnackBar.show(
        context,
        localizedErrorMessage(context.l10n, failure.code),
      ),
      (joined) => context.go(AppRoutes.roomWaiting(joined.roomId)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FriendInvitesCubit, FriendInvitesState>(
      bloc: invites,
      builder: (context, state) {
        if (state.invites.isEmpty) return const SizedBox.shrink();
        final invite = state.invites.first;
        final joiningId = state.joiningInviteId;
        return FriendInviteCard(
          key: ValueKey(invite.id),
          invite: invite,
          isJoining: joiningId == invite.id,
          disabled: joiningId != null && joiningId != invite.id,
          onJoin: () => _join(context, invite),
          onDecline: () => unawaited(invites.decline(invite)),
        );
      },
    );
  }
}

void main() {
  setUpAll(loadGameFonts);

  group('invite card', () {
    testWidgets('shows the newest invite with Join and Not now', (
      tester,
    ) async {
      final invites = FakeFriendInvitesCubit(
        invites: [
          _invite('new', 'r-new', 'Layla'),
          _invite('old', 'r-old', 'Omar'),
        ],
      );
      await _pumpInvite(tester, invites: invites);

      expect(find.byKey(const Key('home-friend-invite-card')), findsOneWidget);
      expect(find.text('Layla invited you to play'), findsOneWidget);
      expect(find.textContaining('Omar'), findsNothing);
      expect(find.text('Join'), findsOneWidget);
      expect(find.text('Not now'), findsOneWidget);
    });

    testWidgets('Join success goes to that waiting room', (tester) async {
      final invites = FakeFriendInvitesCubit(
        invites: [_invite('i1', 'room-42', 'Layla')],
      );
      await _pumpInvite(tester, invites: invites);

      await tester.tap(find.byKey(const Key('friend-invite-join')));
      await _settle(tester);

      expect(invites.accepted, ['i1']);
      expect(find.text('page:/room/:roomId/waiting'), findsOneWidget);
      expect(
        GoRouter.of(
          tester.element(find.byType(Scaffold).last),
        ).routerDelegate.currentConfiguration.uri.path,
        AppRoutes.roomWaiting('room-42'),
      );
    });

    testWidgets('Join failure stays on Home with a friendly snackbar', (
      tester,
    ) async {
      final invites =
          FakeFriendInvitesCubit(invites: [_invite('i1', 'room-42', 'Layla')])
            ..acceptResult = const Left(
              ServerFailure('ROOM_FULL', code: AppErrorCode.roomFull),
            );
      await _pumpInvite(tester, invites: invites);

      await tester.tap(find.byKey(const Key('friend-invite-join')));
      await _settle(tester);

      expect(find.text('page:/room/:roomId/waiting'), findsNothing);
      expect(find.byKey(const Key('home-friend-invite-card')), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.textContaining('ROOM_FULL'), findsNothing);
    });

    testWidgets('while joining the buttons do not react twice', (tester) async {
      final gate = Completer<void>();
      final invites = FakeFriendInvitesCubit(
        invites: [_invite('i1', 'room-42', 'Layla')],
      )..acceptGate = gate;
      await _pumpInvite(tester, invites: invites);

      await tester.tap(find.byKey(const Key('friend-invite-join')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('friend-invite-join')));
      await tester.tap(find.byKey(const Key('friend-invite-not-now')));
      await tester.pump();

      expect(invites.accepted, ['i1']);
      expect(invites.declined, isEmpty);

      gate.complete();
      await _settle(tester);
    });

    testWidgets('Not now hides the card', (tester) async {
      final invites = FakeFriendInvitesCubit(
        invites: [_invite('i1', 'room-42', 'Layla')],
      );
      await _pumpInvite(tester, invites: invites);

      await tester.tap(find.byKey(const Key('friend-invite-not-now')));
      await tester.pump();

      expect(invites.declined, ['i1']);
      expect(find.byKey(const Key('home-friend-invite-card')), findsNothing);
    });

    testWidgets('Arabic RTL', (tester) async {
      final invites = FakeFriendInvitesCubit(
        invites: [_invite('i1', 'room-42', 'ليلى')],
      );
      await _pumpInvite(tester, invites: invites, locale: const Locale('ar'));

      expect(find.text('ليلى عزمك تلعبوا'), findsOneWidget);
      expect(find.text('انضم'), findsOneWidget);
      expect(find.text('مش دلوقتي'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets(
      'invite card fits 320 px at 1.3 scale (${locale.languageCode})',
      (tester) async {
        await _pumpInvite(
          tester,
          invites: FakeFriendInvitesCubit(
            invites: [
              _invite('i1', 'r', 'A very long inviter name that wraps'),
            ],
          ),
          size: const Size(320, 800),
          textScale: 1.3,
          locale: locale,
        );
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const Key('home-friend-invite-card')),
          findsOneWidget,
        );
      },
    );
  }
}
