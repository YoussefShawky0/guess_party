import 'dart:async';
import 'dart:math' as math;

import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/features/friends/domain/entities/friend_room_invite.dart';
import 'package:guess_party/features/friends/domain/repositories/friends_repository.dart';

class FriendInvitesState extends Equatable {
  const FriendInvitesState({this.invites = const [], this.joiningInviteId});

  /// Usable invites, newest first.
  final List<FriendRoomInvite> invites;

  /// The invite being accepted; disable every invite button while set.
  final String? joiningInviteId;

  @override
  List<Object?> get props => [invites, joiningInviteId];
}

/// Live room invites from friends. The tab shell owns the subscription.
class FriendInvitesCubit extends Cubit<FriendInvitesState> {
  FriendInvitesCubit({
    required FriendsRepository repository,
    required this.userId,
    AnalyticsService analytics = const NoopAnalyticsService(),
  }) : _repository = repository,
       _analytics = analytics,
       super(const FriendInvitesState());

  final FriendsRepository _repository;
  final AnalyticsService _analytics;
  final String userId;

  final _hiddenInviteIds = <String>{};
  final _expiryClock = Stopwatch();
  StreamSubscription<void>? _subscription;
  Future<void>? _subscriptionCancellation;
  Timer? _expiryTimer;
  Timer? _retryTimer;
  int _refreshVersion = 0;
  int _watchVersion = 0;
  int _retrySeconds = 1;
  bool _started = false;
  bool _closing = false;

  bool get _inactive => isClosed || _closing;

  /// Subscribes and loads. Safe to call twice. Failures stay silent.
  void start() {
    if (_inactive || _started) return;
    _started = true;
    _subscribe();
    unawaited(refresh());
  }

  void _subscribe() {
    final version = ++_watchVersion;
    try {
      _subscription = _repository
          .watchMyRoomInviteChanges(userId: userId)
          .listen(
            (_) {
              if (_inactive || version != _watchVersion) return;
              _retrySeconds = 1;
              unawaited(refresh());
            },
            onError: (Object _) => unawaited(_reconnect(version)),
            onDone: () => unawaited(_reconnect(version)),
          );
    } catch (_) {
      unawaited(_reconnect(version));
    }
  }

  Future<void> _reconnect(int version) async {
    if (_inactive || version != _watchVersion) return;
    ++_watchVersion;
    final cancellation = _cancelSubscription();
    _subscriptionCancellation = cancellation;
    await cancellation;
    if (_inactive) return;
    _subscriptionCancellation = null;
    _retryTimer = Timer(Duration(seconds: _retrySeconds), _subscribe);
    _retrySeconds = math.min(_retrySeconds * 2, 30);
  }

  Future<void> _cancelSubscription() async {
    final subscription = _subscription;
    _subscription = null;
    try {
      await subscription?.cancel();
    } catch (_) {
      // Cleanup failure should not prevent another connection.
    }
  }

  /// Refetches (app resumed).
  Future<void> refresh() async {
    if (_inactive) return;
    final version = ++_refreshVersion;
    final result = await _repository.getMyRoomInvites();
    if (_inactive || version != _refreshVersion) return;
    result.fold((_) {}, (invites) {
      _expiryTimer?.cancel();
      _expiryClock
        ..reset()
        ..start();
      final visible = invites.where(
        (invite) =>
            invite.expiresIn > Duration.zero &&
            !_hiddenInviteIds.contains(invite.id),
      );
      _showInvites(visible, joiningInviteId: state.joiningInviteId);
      _scheduleExpiry(Duration.zero);
    });
  }

  void _scheduleExpiry(Duration elapsed) {
    if (state.invites.isEmpty) return;
    final nextExpiry = state.invites
        .map((invite) => invite.expiresIn)
        .reduce((first, second) => first <= second ? first : second);
    _expiryTimer = Timer(nextExpiry - elapsed, () {
      if (_inactive) return;
      // Account for late timer callbacks using a monotonic clock.
      final measured = _expiryClock.elapsed;
      final now = measured > nextExpiry ? measured : nextExpiry;
      _showInvites(
        state.invites.where((invite) => invite.expiresIn > now),
        joiningInviteId: state.joiningInviteId,
      );
      _scheduleExpiry(now);
    });
  }

  /// On failure the invite disappears if it can no longer be used, and stays
  /// when a retry makes sense (for example no connection).
  ResultFuture<JoinedFriendRoom> accept(FriendRoomInvite invite) async {
    if (_inactive || state.joiningInviteId != null) {
      return const Left(
        ServerFailure(
          'Accept invite unavailable',
          code: AppErrorCode.duplicateAction,
        ),
      );
    }
    if (_hiddenInviteIds.contains(invite.id)) {
      return const Left(
        ServerFailure('Invite dismissed', code: AppErrorCode.inviteNotFound),
      );
    }
    emit(
      FriendInvitesState(invites: state.invites, joiningInviteId: invite.id),
    );
    final result = await _repository.acceptRoomInvite(invite.id);
    if (_inactive) return result;

    final retain = result.fold(
      (failure) => switch (failure.code) {
        AppErrorCode.network ||
        AppErrorCode.unknown ||
        AppErrorCode.roomFull => true,
        _ => false,
      },
      (_) {
        _analytics.track(const FriendInviteAnsweredEvent(accepted: true));
        return false;
      },
    );
    if (!retain) _hiddenInviteIds.add(invite.id);
    _showInvites(
      state.invites.where((card) => !_hiddenInviteIds.contains(card.id)),
    );
    return result;
  }

  /// Hides the card at once; telling the server is best effort.
  Future<void> decline(FriendRoomInvite invite) async {
    if (_inactive ||
        state.joiningInviteId != null ||
        !_hiddenInviteIds.add(invite.id)) {
      return;
    }
    _showInvites(state.invites.where((card) => card.id != invite.id));

    final result = await _repository.declineRoomInvite(invite.id);
    if (_inactive) return;
    if (result.isRight()) {
      _analytics.track(const FriendInviteAnsweredEvent(accepted: false));
    }
  }

  void _showInvites(
    Iterable<FriendRoomInvite> invites, {
    String? joiningInviteId,
  }) {
    final visible = List<FriendRoomInvite>.unmodifiable(invites);
    if (visible.isEmpty) {
      _expiryTimer?.cancel();
      _expiryClock.stop();
    }
    emit(
      FriendInvitesState(invites: visible, joiningInviteId: joiningInviteId),
    );
  }

  @override
  Future<void> close() async {
    _closing = true;
    _expiryTimer?.cancel();
    _expiryClock.stop();
    _retryTimer?.cancel();
    await (_subscriptionCancellation ?? _cancelSubscription());
    await super.close();
  }
}
