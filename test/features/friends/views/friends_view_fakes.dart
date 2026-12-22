import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/friends/domain/entities/friend_person.dart';
import 'package:guess_party/features/friends/domain/entities/friend_relation.dart';
import 'package:guess_party/features/friends/domain/entities/friend_room_invite.dart';
import 'package:guess_party/features/friends/domain/entities/friends_overview.dart';
import 'package:guess_party/features/friends/domain/repositories/friends_repository.dart';
import 'package:guess_party/features/friends/presentation/cubit/friend_invites_cubit.dart';
import 'package:guess_party/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:guess_party/features/friends/presentation/cubit/invite_friends_cubit.dart';
import 'package:guess_party/features/friends/presentation/cubit/room_friends_cubit.dart';
import 'package:guess_party/l10n/app_localizations.dart';

/// The cubits under test take a repository, but every method they expose is
/// overridden below, so the repository is never called.
class UnusedFriendsRepository implements FriendsRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('Repository must not be used: ${invocation.memberName}');
}

FriendPerson person(String id, String name, {String? avatarId}) =>
    FriendPerson(userId: id, displayName: name, avatarId: avatarId);

const failure = ServerFailure('x', code: AppErrorCode.network);

class FakeFriendsCubit extends FriendsCubit {
  FakeFriendsCubit({FriendsState initial = const FriendsState()})
    : super(repository: UnusedFriendsRepository()) {
    if (initial != const FriendsState()) emit(initial);
  }

  /// Emitted by the next [load]; null leaves the state alone.
  FriendsState? stateOnLoad;
  Completer<void>? loadGate;
  int loads = 0;

  Either<Failure, FriendRequestOutcome> addResult = const Right(
    FriendRequestOutcome.sent,
  );
  AppErrorCode? actionResult;
  final List<String> addedCodes = [];
  final List<String> calls = [];

  void setState(FriendsState state) => emit(state);

  @override
  Future<void> load() async {
    loads++;
    if (loadGate != null) await loadGate!.future;
    if (stateOnLoad != null) emit(stateOnLoad!);
  }

  @override
  Future<Either<Failure, FriendRequestOutcome>> addByCode(String code) async {
    addedCodes.add(code);
    return addResult;
  }

  @override
  Future<AppErrorCode?> respond(String userId, {required bool accept}) async {
    calls.add('respond:$userId:$accept');
    return actionResult;
  }

  @override
  Future<AppErrorCode?> remove(String userId) async {
    calls.add('remove:$userId');
    return actionResult;
  }

  @override
  Future<AppErrorCode?> block(String userId) async {
    calls.add('block:$userId');
    return actionResult;
  }

  @override
  Future<AppErrorCode?> unblock(String userId) async {
    calls.add('unblock:$userId');
    return actionResult;
  }
}

class FakeFriendInvitesCubit extends FriendInvitesCubit {
  FakeFriendInvitesCubit({List<FriendRoomInvite> invites = const []})
    : super(repository: UnusedFriendsRepository(), userId: 'u1') {
    if (invites.isNotEmpty) emit(FriendInvitesState(invites: invites));
  }

  Either<Failure, JoinedFriendRoom>? acceptResult;
  Completer<void>? acceptGate;
  int starts = 0;
  int refreshes = 0;
  final List<String> accepted = [];
  final List<String> declined = [];

  @override
  void start() => starts++;

  @override
  Future<void> refresh() async => refreshes++;

  @override
  Future<Either<Failure, JoinedFriendRoom>> accept(
    FriendRoomInvite invite,
  ) async {
    accepted.add(invite.id);
    emit(
      FriendInvitesState(invites: state.invites, joiningInviteId: invite.id),
    );
    if (acceptGate != null) await acceptGate!.future;
    emit(FriendInvitesState(invites: state.invites));
    return acceptResult ??
        Right(JoinedFriendRoom(roomId: invite.roomId, username: 'Sam'));
  }

  @override
  Future<void> decline(FriendRoomInvite invite) async {
    declined.add(invite.id);
    emit(
      FriendInvitesState(
        invites: [
          for (final i in state.invites)
            if (i.id != invite.id) i,
        ],
      ),
    );
  }
}

class FakeRoomFriendsCubit extends RoomFriendsCubit {
  FakeRoomFriendsCubit({Map<String, FriendRelation> relations = const {}})
    : super(repository: UnusedFriendsRepository(), roomId: 'room-1') {
    emit(RoomFriendsState(relations: relations));
  }

  int loads = 0;
  bool closed = false;
  Either<Failure, FriendRequestOutcome> addResult = const Right(
    FriendRequestOutcome.sent,
  );
  final List<String> added = [];

  @override
  Future<void> load() async => loads++;

  @override
  Future<Either<Failure, FriendRequestOutcome>> add(String playerId) async {
    added.add(playerId);
    return addResult;
  }

  @override
  Future<void> close() {
    closed = true;
    return super.close();
  }
}

class FakeInviteFriendsCubit extends InviteFriendsCubit {
  FakeInviteFriendsCubit({
    InviteFriendsState initial = const InviteFriendsState(),
  }) : super(repository: UnusedFriendsRepository(), roomId: 'room-1') {
    if (initial != const InviteFriendsState()) emit(initial);
  }

  int loads = 0;
  bool closed = false;
  InviteFriendsState? stateOnLoad;
  AppErrorCode? inviteResult;
  final List<String> invited = [];

  void setState(InviteFriendsState state) => emit(state);

  @override
  Future<void> load() async {
    loads++;
    if (stateOnLoad != null) emit(stateOnLoad!);
  }

  @override
  Future<AppErrorCode?> invite(String userId) async {
    invited.add(userId);
    if (inviteResult == null) {
      emit(
        InviteFriendsState(
          friends: state.friends,
          invitedUserIds: {...state.invitedUserIds, userId},
        ),
      );
    }
    return inviteResult;
  }

  @override
  Future<void> close() {
    closed = true;
    return super.close();
  }
}

/// A router that shows [home] at `/` and records pushes to the named routes.
GoRouter testRouter({
  required Widget home,
  String initialLocation = '/',
  List<String> pages = const [],
}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(path: '/', builder: (_, __) => home),
      for (final path in pages)
        GoRoute(
          path: path,
          builder: (_, __) => Scaffold(body: Text('page:$path')),
        ),
    ],
  );
}

Widget routerApp(
  GoRouter router, {
  Locale locale = const Locale('en'),
  double textScale = 1,
  ThemeData? theme,
}) {
  return MaterialApp.router(
    routerConfig: router,
    theme: theme ?? AppTheme.darkTheme,
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
  );
}

FriendsOverview sampleOverview({
  String code = 'ABCD2345',
  bool friends = true,
  bool incoming = true,
  bool outgoing = true,
  bool blocked = true,
}) => FriendsOverview(
  myFriendCode: code,
  friends: friends ? [person('f1', 'Layla'), person('f2', 'Omar')] : const [],
  incoming: incoming ? [person('i1', 'Nour')] : const [],
  outgoing: outgoing ? [person('o1', 'Hana')] : const [],
  blocked: blocked ? [person('b1', 'Karim')] : const [],
);

Widget providerFor<C extends StateStreamableSource<Object?>>(
  C cubit,
  Widget child,
) => BlocProvider<C>.value(value: cubit, child: child);
