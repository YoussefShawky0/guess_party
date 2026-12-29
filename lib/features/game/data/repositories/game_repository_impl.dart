import 'package:dartz/dartz.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/utils/error_handler.dart';
import 'package:guess_party/core/utils/watch_with_retry.dart';
import 'package:guess_party/features/auth/data/models/player_model.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/data/datasources/game_remote_data_source.dart';
import 'package:guess_party/features/game/data/models/character_model.dart';
import 'package:guess_party/features/game/domain/entities/finalize_voting_result.dart';
import 'package:guess_party/features/game/domain/entities/game_state.dart';
import 'package:guess_party/features/game/domain/entities/local_role_reveal_bundle.dart';
import 'package:guess_party/features/game/domain/entities/local_role_reveal_data.dart';
import 'package:guess_party/features/game/domain/entities/online_round_unavailable.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/domain/repositories/game_repository.dart';
import 'package:guess_party/features/room/data/datasources/room_remote_data_source.dart';
import 'package:guess_party/features/room/domain/entities/room.dart';

class GameRepositoryImpl implements GameRepository {
  final GameRemoteDataSource remoteDataSource;
  final RoomRemoteDataSource roomRemoteDataSource;

  GameRepositoryImpl({
    required this.remoteDataSource,
    required this.roomRemoteDataSource,
  });

  Future<Failure> _serverFailure(
    String operation,
    Object error,
    StackTrace stackTrace, {
    Map<String, Object?> data = const {},
  }) async {
    await ErrorHandler.reportException(
      error,
      stackTrace: stackTrace,
      operation: operation,
      data: data,
    );
    return ServerFailure.from(error);
  }

  @override
  Future<Either<Failure, RoundInfo>> getCurrentRound({
    required String roomId,
  }) async {
    try {
      final model = await remoteDataSource.getCurrentRound(roomId: roomId);
      return Right(model.toEntity());
    } catch (error, stackTrace) {
      final failure = ServerFailure.from(error);
      if (_isRoundUnavailable(failure)) return Left(failure);
      return Left(
        await _serverFailure(
          'getCurrentRound',
          error,
          stackTrace,
          data: {'roomId': roomId},
        ),
      );
    }
  }

  bool _isRoundUnavailable(Failure failure) =>
      failure.code == AppErrorCode.roundNotFound ||
      failure.code == AppErrorCode.roundParticipantRequired;

  @override
  Future<Either<Failure, GameState>> getGameState({
    required String roomId,
    required String currentPlayerId,
  }) async {
    try {
      final results = await Future.wait<Object>([
        getCurrentRound(roomId: roomId),
        remoteDataSource.getRoomPlayers(roomId: roomId),
        remoteDataSource.getPlayerScores(roomId: roomId),
        roomRemoteDataSource.getRoomDetails(roomId: roomId),
      ]);
      final round = results[0] as Either<Failure, RoundInfo>;
      final players = (results[1] as List<PlayerModel>)
          .map((model) => model.toEntity())
          .toList();
      final scores = results[2] as Map<String, int>;
      final room = results[3] as Room;

      final finished = room.status == 'finished';
      final missingRound = round.fold(_isRoundUnavailable, (_) => false);
      if (room.gameMode == 'online' &&
          (finished ||
              (room.status == 'active' &&
                  missingRound &&
                  players.any((p) => p.userId == currentPlayerId)))) {
        return Left(
          OnlineRoundUnavailable(
            players: players,
            finished: finished,
            roundNumber: room.currentRound,
          ),
        );
      }

      return round.map(
        (round) => GameState(
          roomId: roomId,
          currentRound: round,
          players: players,
          currentPlayerId: currentPlayerId,
          totalRounds: room.maxRounds,
          roundDuration: room.roundDuration,
          playerScores: scores,
          gameMode: room.gameMode,
          category: room.category,
        ),
      );
    } catch (error, stackTrace) {
      return Left(
        await _serverFailure(
          'getGameState',
          error,
          stackTrace,
          data: {'roomId': roomId},
        ),
      );
    }
  }

  @override
  Future<Either<Failure, void>> submitHint({
    required String roundId,
    required String playerId,
    required String hint,
  }) async {
    try {
      await remoteDataSource.submitHint(
        roundId: roundId,
        playerId: playerId,
        hint: hint,
      );
      return const Right(null);
    } catch (error, stackTrace) {
      return Left(await _serverFailure('submitHint', error, stackTrace));
    }
  }

  @override
  Future<Either<Failure, void>> submitVote({
    required String roundId,
    required String voterId,
    required String votedPlayerId,
  }) async {
    try {
      await remoteDataSource.submitVote(
        roundId: roundId,
        voterId: voterId,
        votedPlayerId: votedPlayerId,
      );
      return const Right(null);
    } catch (error, stackTrace) {
      return Left(await _serverFailure('submitVote', error, stackTrace));
    }
  }

  @override
  Future<Either<Failure, RoundInfo>> advanceToVoting({
    required String roundId,
  }) async {
    try {
      await remoteDataSource.advanceToVoting(roundId: roundId);
      final snapshot = await remoteDataSource.getRoundSnapshot(
        roundId: roundId,
      );
      return Right(snapshot.toEntity());
    } catch (error, stackTrace) {
      return Left(await _serverFailure('advanceToVoting', error, stackTrace));
    }
  }

  @override
  Future<Either<Failure, FinalizeVotingResult>> finalizeVoting({
    required String roundId,
    required String reason,
  }) async {
    try {
      final result = await remoteDataSource.finalizeVoting(
        roundId: roundId,
        reason: reason,
      );
      return Right(result);
    } catch (error, stackTrace) {
      return Left(await _serverFailure('finalizeVoting', error, stackTrace));
    }
  }

  @override
  Future<Either<Failure, void>> extendLocalRoleReveal({
    required String roundId,
    required int seconds,
  }) async {
    try {
      await remoteDataSource.extendLocalRoleReveal(
        roundId: roundId,
        seconds: seconds,
      );
      return const Right(null);
    } catch (error, stackTrace) {
      return Left(
        await _serverFailure('extendLocalRoleReveal', error, stackTrace),
      );
    }
  }

  @override
  Future<Either<Failure, LocalRoleRevealBundle>> getLocalRoleRevealBundle({
    required String roundId,
  }) async {
    try {
      return Right(
        await remoteDataSource.getLocalRoleRevealBundle(roundId: roundId),
      );
    } catch (error, stackTrace) {
      return Left(
        await _serverFailure('getLocalRoleRevealBundle', error, stackTrace),
      );
    }
  }

  @override
  Future<Either<Failure, LocalRoleRevealData>> getLocalRoleRevealData({
    required String roomId,
  }) async {
    try {
      final round = await remoteDataSource.getCurrentRound(roomId: roomId);
      final bundle = await remoteDataSource.getLocalRoleRevealBundle(
        roundId: round.id,
      );
      final results = await Future.wait<Object>([
        remoteDataSource.getCharacter(characterId: bundle.characterId),
        remoteDataSource.getRoomPlayers(roomId: roomId),
      ]);
      final character = results[0] as CharacterModel;
      final players = results[1] as List<PlayerModel>;
      return Right(
        LocalRoleRevealData(
          roundId: bundle.roundId,
          imposterPlayerId: bundle.imposterPlayerId,
          character: character.toEntity(),
          players: players.map((player) => player.toEntity()).toList(),
        ),
      );
    } catch (error, stackTrace) {
      return Left(
        await _serverFailure('getLocalRoleRevealData', error, stackTrace),
      );
    }
  }

  @override
  Future<Either<Failure, RoundInfo>> createNextRound({
    required String roomId,
    required int expectedRoundNumber,
  }) async {
    try {
      final roundId = await remoteDataSource.createNextRoundCommand(
        roomId: roomId,
        expectedRoundNumber: expectedRoundNumber,
      );
      final snapshot = await remoteDataSource.getRoundSnapshot(
        roundId: roundId,
      );
      return Right(snapshot.toEntity());
    } catch (error, stackTrace) {
      return Left(
        await _serverFailure(
          'createNextRound',
          error,
          stackTrace,
          data: {'roomId': roomId, 'expectedRoundNumber': expectedRoundNumber},
        ),
      );
    }
  }

  @override
  Future<Either<Failure, void>> finishGame({required String roomId}) async {
    try {
      await remoteDataSource.finishGameCommand(roomId: roomId);
      return const Right(null);
    } catch (error, stackTrace) {
      return Left(await _serverFailure('finishGame', error, stackTrace));
    }
  }

  @override
  Future<Either<Failure, List<Player>>> getRoomPlayers({
    required String roomId,
  }) async {
    try {
      final models = await remoteDataSource.getRoomPlayers(roomId: roomId);
      return Right(
        models.map((model) => model.toEntity()).toList(growable: false),
      );
    } catch (error, stackTrace) {
      return Left(
        await _serverFailure(
          'getRoomPlayers',
          error,
          stackTrace,
          data: {'roomId': roomId},
        ),
      );
    }
  }

  @override
  Stream<RoundInfo> watchRoundUpdates({required String roundId}) {
    return watchWithRetry<Map<String, dynamic>, RoundInfo>(
      streamFactory: () =>
          remoteDataSource.watchRoundRevision(roundId: roundId),
      eventMapper: (event) async => (await remoteDataSource.getRoundSnapshot(
        roundId: roundId,
      )).toEntity().copyWith(revision: event['revision'] as int?),
      operationName: 'watchRoundUpdates',
      logData: {'roundId': roundId},
    );
  }

  @override
  Stream<List<Player>> watchRoomPlayers({required String roomId}) {
    return watchWithRetry<List<PlayerModel>, List<Player>>(
      streamFactory: () => remoteDataSource.watchPlayersChanges(roomId: roomId),
      eventMapper: (players) =>
          players.map((player) => player.toEntity()).toList(growable: false),
      operationName: 'watchRoomPlayers',
      logData: {'roomId': roomId},
    );
  }

  @override
  Stream<String> watchRoomStatus({required String roomId}) {
    return watchWithRetry<String, String>(
      streamFactory: () => remoteDataSource.watchRoomStatus(roomId: roomId),
      eventMapper: (status) => status,
      operationName: 'watchRoomStatus',
      logData: {'roomId': roomId},
    );
  }

  @override
  Future<Either<Failure, void>> updateCurrentPlayerPresence({
    required String roomId,
    required String userId,
    required bool isOnline,
  }) async {
    try {
      await remoteDataSource.updateCurrentPlayerPresence(
        roomId: roomId,
        userId: userId,
        isOnline: isOnline,
      );
      return const Right(null);
    } catch (error, stackTrace) {
      return Left(
        await _serverFailure(
          'updateCurrentPlayerPresence',
          error,
          stackTrace,
          data: {'roomId': roomId, 'isOnline': isOnline},
        ),
      );
    }
  }
}
