import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/features/game/domain/entities/game_state.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// Analytics events and crash breadcrumbs of one game.
class GameTracker {
  GameTracker(this._analytics);

  final AnalyticsService _analytics;
  bool _gameStartedLogged = false;

  /// Logged once per tracker, when the first round of a game is loaded.
  void gameStarted(GameState game) {
    if (_gameStartedLogged || game.currentRound.roundNumber != 1) return;
    _gameStartedLogged = true;
    _analytics.track(
      GameStartedEvent(
        mode: game.gameMode,
        category: game.category,
        players: game.players.length,
        rounds: game.totalRounds,
      ),
    );
  }

  void gameFinished(GameState game) {
    _analytics.track(
      GameFinishedEvent(
        mode: game.gameMode,
        category: game.category,
        rounds: game.totalRounds,
      ),
    );
  }

  void leftEarly(GameState game) {
    _analytics.track(
      GameLeftEarlyEvent(
        mode: game.gameMode,
        phase: game.currentRound.phase.name,
      ),
    );
  }

  void addBreadcrumb(String message, {Map<String, Object?> data = const {}}) {
    Sentry.addBreadcrumb(
      Breadcrumb(
        category: 'game',
        message: message,
        level: SentryLevel.info,
        data: data,
      ),
    );
  }
}
