import 'package:equatable/equatable.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';

class GameState extends Equatable {
  final String roomId;
  final RoundInfo currentRound;
  final List<Player> players;
  final String currentPlayerId;
  final int totalRounds;
  final int roundDuration; // in seconds
  final Map<String, int> playerScores; // playerId -> score
  final String gameMode; // 'online' or 'local'
  final String category; // room category (analytics only)

  const GameState({
    required this.roomId,
    required this.currentRound,
    required this.players,
    required this.currentPlayerId,
    required this.totalRounds,
    required this.roundDuration,
    required this.playerScores,
    required this.gameMode,
    this.category = '',
  });

  bool get isImposter => currentRound.isImposter(currentPlayerId);

  bool get canVote =>
      currentRound.phase == GamePhase.voting &&
      currentRound.getPlayerVote(currentPlayerId) == null;

  bool get isLastRound => currentRound.roundNumber >= totalRounds;

  GameState copyWith({
    String? roomId,
    RoundInfo? currentRound,
    List<Player>? players,
    String? currentPlayerId,
    int? totalRounds,
    int? roundDuration,
    Map<String, int>? playerScores,
    String? gameMode,
    String? category,
  }) {
    return GameState(
      roomId: roomId ?? this.roomId,
      currentRound: currentRound ?? this.currentRound,
      players: players ?? this.players,
      currentPlayerId: currentPlayerId ?? this.currentPlayerId,
      totalRounds: totalRounds ?? this.totalRounds,
      roundDuration: roundDuration ?? this.roundDuration,
      playerScores: playerScores ?? this.playerScores,
      gameMode: gameMode ?? this.gameMode,
      category: category ?? this.category,
    );
  }

  @override
  List<Object?> get props => [
    roomId,
    currentRound,
    players,
    currentPlayerId,
    totalRounds,
    roundDuration,
    playerScores,
    gameMode,
    category,
  ];
}
