import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/features/challenges/domain/entities/weekly_challenges.dart';
import 'package:guess_party/features/challenges/domain/repositories/challenges_repository.dart';

/// Challenges this cubit's load just learned about, to say once.
class ChallengeAnnouncement extends Equatable {
  const ChallengeAnnouncement({required this.id, required this.keys});

  /// Grows with every announcement, so listeners can tell a new one from an
  /// old one that is still in the state.
  final int id;
  final List<ChallengeKey> keys;

  @override
  List<Object?> get props => [id, keys];
}

class ChallengesState extends Equatable {
  const ChallengesState({
    this.data,
    this.isLoading = false,
    this.loadError,
    this.announcement,
  });

  /// Last known data; kept while refreshing and after a failed refresh.
  final WeeklyChallenges? data;
  final bool isLoading;

  /// Set when the last load failed; cleared by the next load.
  final AppErrorCode? loadError;

  /// The latest `newly_earned` this cubit saw. Stays in the state; compare
  /// [ChallengeAnnouncement.id] to know whether it is new.
  final ChallengeAnnouncement? announcement;

  /// Data that is fresh enough to show where a failure must hide it (Home).
  WeeklyChallenges? get dataIfCurrent => loadError == null ? data : null;

  @override
  List<Object?> get props => [data, isLoading, loadError, announcement];
}

/// Weekly challenges: loading them also stores what I earned, so the server
/// hands `newly_earned` to whoever asks first (Game Over, Home or the screen).
class ChallengesCubit extends Cubit<ChallengesState> {
  ChallengesCubit({
    required ChallengesRepository repository,
    AnalyticsService analytics = const NoopAnalyticsService(),
    Future<void> Function()? refreshRewards,
  }) : _repository = repository,
       _analytics = analytics,
       _refreshRewards = refreshRewards,
       super(const ChallengesState());

  final ChallengesRepository _repository;
  final AnalyticsService _analytics;
  final Future<void> Function()? _refreshRewards;

  /// Overlapping loads share one request. A response is never dropped as
  /// stale: it may carry `newly_earned`, which the server will not repeat.
  Future<void>? _inFlight;
  int _announcements = 0;
  final Set<String> _announced = {};

  /// Once per opened screen, not per reload.
  void trackViewed() => _analytics.track(const ChallengesViewedEvent());

  /// First load, retry, pull to refresh and every "Home is shown again".
  Future<void> load() {
    if (isClosed) return Future.value();
    return _inFlight ??= _load().whenComplete(() => _inFlight = null);
  }

  Future<void> _load() async {
    emit(
      ChallengesState(
        data: state.data,
        isLoading: true,
        announcement: state.announcement,
      ),
    );

    final result = await _repository.sync();
    final refresh = _refreshRewards;
    if (refresh != null) unawaited(refresh());

    // Tracked even when the screen is already gone: the server stored these
    // and will not report them again, so this is the only chance.
    final fresh = result.fold(
      (_) => const <ChallengeKey>[],
      (data) => [
        for (final key in data.newlyEarned)
          if (_announced.add('${data.weekStart}/${key.wireName}')) key,
      ],
    );
    for (final key in fresh) {
      _analytics.track(ChallengeCompletedEvent(key: key.wireName));
    }
    if (isClosed) return;

    result.fold(
      (failure) => emit(
        ChallengesState(
          data: state.data,
          loadError: failure.code,
          announcement: state.announcement,
        ),
      ),
      (data) {
        emit(
          ChallengesState(
            data: data,
            announcement: fresh.isEmpty
                ? state.announcement
                : ChallengeAnnouncement(
                    id: ++_announcements,
                    keys: List.unmodifiable(fresh),
                  ),
          ),
        );
      },
    );
  }
}
