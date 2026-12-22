import 'package:dartz/dartz.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/features/challenges/data/datasources/challenges_remote_data_source.dart';
import 'package:guess_party/features/challenges/domain/entities/weekly_challenges.dart';
import 'package:guess_party/features/challenges/domain/repositories/challenges_repository.dart';

class ChallengesRepositoryImpl implements ChallengesRepository {
  ChallengesRepositoryImpl({required this.remoteDataSource});

  final ChallengesRemoteDataSource remoteDataSource;

  @override
  ResultFuture<WeeklyChallenges> sync() async {
    try {
      return Right(await remoteDataSource.sync());
    } catch (error) {
      return Left(ServerFailure.from(error));
    }
  }
}
