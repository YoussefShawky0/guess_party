import 'dart:async';

import 'package:guess_party/core/services/store_service.dart';

/// Product analytics. Events carry no personal data: never add usernames,
/// room codes, user ids, chat text or character names to an event.
abstract class AnalyticsService {
  /// Never throws.
  Future<void> log(AnalyticsEvent event);
}

/// Used by tests, CI and builds without Firebase configuration.
class NoopAnalyticsService implements AnalyticsService {
  const NoopAnalyticsService();

  @override
  Future<void> log(AnalyticsEvent event) async {}
}

extension AnalyticsTracking on AnalyticsService {
  /// Fire-and-forget [log] that can never throw into gameplay.
  void track(AnalyticsEvent event) {
    try {
      unawaited(log(event).catchError((Object _) {}));
    } catch (_) {
      // Analytics must never affect the game.
    }
  }
}

sealed class AnalyticsEvent {
  const AnalyticsEvent();

  String get name;

  /// Values are String or num only (Firebase restriction).
  Map<String, Object> get params => const {};
}

final class GameStartedEvent extends AnalyticsEvent {
  const GameStartedEvent({
    required this.mode,
    required this.category,
    required this.players,
    required this.rounds,
  });

  final String mode;
  final String category;
  final int players;
  final int rounds;

  @override
  String get name => 'game_started';

  @override
  Map<String, Object> get params => {
    'mode': mode,
    'category': category,
    'players': players,
    'rounds': rounds,
  };
}

final class GameFinishedEvent extends AnalyticsEvent {
  const GameFinishedEvent({
    required this.mode,
    required this.category,
    required this.rounds,
  });

  final String mode;
  final String category;
  final int rounds;

  @override
  String get name => 'game_finished';

  @override
  Map<String, Object> get params => {
    'mode': mode,
    'category': category,
    'rounds': rounds,
  };
}

final class GameLeftEarlyEvent extends AnalyticsEvent {
  const GameLeftEarlyEvent({required this.mode, required this.phase});

  final String mode;
  final String phase;

  @override
  String get name => 'game_left_early';

  @override
  Map<String, Object> get params => {'mode': mode, 'phase': phase};
}

final class RoomCreatedEvent extends AnalyticsEvent {
  const RoomCreatedEvent({required this.mode, required this.category});

  final String mode;
  final String category;

  @override
  String get name => 'room_created';

  @override
  Map<String, Object> get params => {'mode': mode, 'category': category};
}

final class RoomJoinedEvent extends AnalyticsEvent {
  const RoomJoinedEvent();

  @override
  String get name => 'room_joined';
}

final class RematchStartedEvent extends AnalyticsEvent {
  const RematchStartedEvent({required this.mode});

  final String mode;

  @override
  String get name => 'rematch_started';

  @override
  Map<String, Object> get params => {'mode': mode};
}

final class RematchInviteAnsweredEvent extends AnalyticsEvent {
  const RematchInviteAnsweredEvent({required this.accepted});

  final bool accepted;

  @override
  String get name => 'rematch_invite_answered';

  @override
  Map<String, Object> get params => {'accepted': accepted ? 'true' : 'false'};
}

/// Where a friend request was sent from.
enum FriendRequestSource { code, gameOver }

final class FriendRequestSentEvent extends AnalyticsEvent {
  const FriendRequestSentEvent({required this.source});

  final FriendRequestSource source;

  @override
  String get name => 'friend_request_sent';

  @override
  Map<String, Object> get params => {
    'source': source == FriendRequestSource.code ? 'code' : 'game_over',
  };
}

final class FriendInviteSentEvent extends AnalyticsEvent {
  const FriendInviteSentEvent();

  @override
  String get name => 'friend_invite_sent';
}

final class FriendInviteAnsweredEvent extends AnalyticsEvent {
  const FriendInviteAnsweredEvent({required this.accepted});

  final bool accepted;

  @override
  String get name => 'friend_invite_answered';

  @override
  Map<String, Object> get params => {'accepted': accepted ? 'true' : 'false'};
}

/// No params: who the friend is must never reach analytics.
final class FriendHistoryOpenedEvent extends AnalyticsEvent {
  const FriendHistoryOpenedEvent();

  @override
  String get name => 'friend_history_opened';
}

final class ChallengesViewedEvent extends AnalyticsEvent {
  const ChallengesViewedEvent();

  @override
  String get name => 'challenges_viewed';
}

final class ChallengeCompletedEvent extends AnalyticsEvent {
  const ChallengeCompletedEvent({required this.key});

  /// The challenge key (for example `spot_impostor`), never a player value.
  final String key;

  @override
  String get name => 'challenge_completed';

  @override
  Map<String, Object> get params => {'key': key};
}

/// Cup events carry no ids, names or codes.
final class CupCreatedEvent extends AnalyticsEvent {
  const CupCreatedEvent();

  @override
  String get name => 'cup_created';
}

final class CupJoinedEvent extends AnalyticsEvent {
  const CupJoinedEvent();

  @override
  String get name => 'cup_joined';
}

final class CupRoomChosenEvent extends AnalyticsEvent {
  const CupRoomChosenEvent();

  @override
  String get name => 'cup_room_chosen';
}

final class CupViewedEvent extends AnalyticsEvent {
  const CupViewedEvent();

  @override
  String get name => 'cup_viewed';
}

final class StatsViewedEvent extends AnalyticsEvent {
  const StatsViewedEvent();

  @override
  String get name => 'stats_viewed';
}

final class BadgeUnlockedEvent extends AnalyticsEvent {
  const BadgeUnlockedEvent({required this.badge});

  /// The badge id name (for example `champion`), never a player value.
  final String badge;

  @override
  String get name => 'badge_unlocked';

  @override
  Map<String, Object> get params => {'badge': badge};
}

/// Where the store was opened from.
enum StoreSource { profile, settings, avatarPicker, gameOver }

/// Store events carry the product id only: no prices, tokens or accounts.
final class StoreOpenedEvent extends AnalyticsEvent {
  const StoreOpenedEvent({required this.source});

  final StoreSource source;

  @override
  String get name => 'store_opened';

  @override
  Map<String, Object> get params => {
    'source': switch (source) {
      StoreSource.profile => 'profile',
      StoreSource.settings => 'settings',
      StoreSource.avatarPicker => 'avatar_picker',
      StoreSource.gameOver => 'game_over',
    },
  };
}

final class StoreCheckoutStartedEvent extends AnalyticsEvent {
  const StoreCheckoutStartedEvent({required this.product});

  final StoreProduct product;

  @override
  String get name => 'store_checkout_started';

  @override
  Map<String, Object> get params => {'product': product.id};
}

/// The steps of the locked-avatar sheet and of a 24-hour avatar trial.
enum AvatarSheetStep {
  opened('avatar_sheet_opened'),
  checkoutStarted('avatar_sheet_checkout_started'),
  trialStarted('avatar_trial_started'),
  trialEarned('avatar_trial_earned'),
  trialDismissed('avatar_trial_dismissed'),
  trialUnavailable('avatar_trial_unavailable'),
  trialEnded('avatar_trial_ended'),
  packBoughtAfterTrial('avatar_pack_bought_after_trial');

  const AvatarSheetStep(this.eventName);

  final String eventName;
}

/// Carries the product id of the avatar's pack only: never the avatar, the
/// account or a price.
final class AvatarSheetEvent extends AnalyticsEvent {
  const AvatarSheetEvent({required this.step, required this.product});

  final AvatarSheetStep step;
  final StoreProduct product;

  @override
  String get name => step.eventName;

  @override
  Map<String, Object> get params => {'product': product.id};
}

final class StoreCheckoutEndedEvent extends AnalyticsEvent {
  const StoreCheckoutEndedEvent({required this.outcome});

  final StoreOutcome outcome;

  @override
  String get name => 'store_checkout_ended';

  @override
  Map<String, Object> get params => {
    'product': outcome.product.id,
    'result': outcome.kind.name,
  };
}
