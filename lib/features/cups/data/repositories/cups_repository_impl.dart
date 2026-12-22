import 'package:dartz/dartz.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/features/cups/data/datasources/cups_remote_data_source.dart';
import 'package:guess_party/features/cups/domain/entities/cup_detail.dart';
import 'package:guess_party/features/cups/domain/entities/cup_summary.dart';
import 'package:guess_party/features/cups/domain/entities/room_cup.dart';
import 'package:guess_party/features/cups/domain/repositories/cups_repository.dart';

class CupsRepositoryImpl implements CupsRepository {
  CupsRepositoryImpl({required this.remoteDataSource});

  final CupsRemoteDataSource remoteDataSource;

  @override
  ResultFuture<String> createCup(String name) =>
      _request(() => remoteDataSource.createCup(name));

  @override
  ResultFuture<String> joinCup(String code) =>
      _request(() => remoteDataSource.joinCup(code));

  @override
  ResultVoid leaveCup(String cupId) =>
      _request(() => remoteDataSource.leaveCup(cupId));

  @override
  ResultFuture<MyCups> getMyCups() => _request(remoteDataSource.getMyCups);

  @override
  ResultFuture<CupDetail> getCup(String cupId) =>
      _request(() => remoteDataSource.getCup(cupId));

  @override
  ResultFuture<RoomCup> setRoomCup({required String roomId, String? cupId}) =>
      _request(() => remoteDataSource.setRoomCup(roomId: roomId, cupId: cupId));

  @override
  ResultFuture<RoomCup> getRoomCup(String roomId) =>
      _request(() => remoteDataSource.getRoomCup(roomId));

  ResultFuture<T> _request<T>(Future<T> Function() request) async {
    try {
      return Right(await request());
    } catch (error) {
      return Left(ServerFailure.from(error));
    }
  }
}
