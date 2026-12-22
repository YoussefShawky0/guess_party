import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/features/game/domain/entities/local_role_reveal_data.dart';
import 'package:guess_party/features/game/domain/repositories/game_repository.dart';

sealed class LocalRoleRevealState extends Equatable {
  const LocalRoleRevealState();

  @override
  List<Object?> get props => [];
}

final class LocalRoleRevealInitial extends LocalRoleRevealState {}

final class LocalRoleRevealLoading extends LocalRoleRevealState {}

final class LocalRoleRevealLoaded extends LocalRoleRevealState {
  final LocalRoleRevealData data;

  const LocalRoleRevealLoaded(this.data);

  @override
  List<Object> get props => [data];
}

final class LocalRoleRevealFailure extends LocalRoleRevealState {
  final AppErrorCode code;

  const LocalRoleRevealFailure(this.code);

  @override
  List<Object> get props => [code];
}

class LocalRoleRevealCubit extends Cubit<LocalRoleRevealState> {
  final GameRepository _repository;

  LocalRoleRevealCubit({required GameRepository repository})
    : _repository = repository,
      super(LocalRoleRevealInitial());

  Future<void> load(String roomId) async {
    if (isClosed) return;
    emit(LocalRoleRevealLoading());
    final result = await _repository.getLocalRoleRevealData(roomId: roomId);
    if (isClosed) return;
    result.fold((failure) => emit(LocalRoleRevealFailure(failure.code)), (
      data,
    ) {
      // A successful load with unusable data would leave the view spinning.
      final usable =
          data.players.isNotEmpty &&
          data.roundId.isNotEmpty &&
          data.imposterPlayerId.isNotEmpty &&
          data.character.id.isNotEmpty;
      emit(
        usable
            ? LocalRoleRevealLoaded(data)
            : const LocalRoleRevealFailure(AppErrorCode.roundNotFound),
      );
    });
  }

  /// Pauses between attempts of [extendReveal]. Tests pass a no-op.
  static const retryDelays = [
    Duration(milliseconds: 500),
    Duration(milliseconds: 1500),
  ];

  /// Adds the reveal time to the hints timer. A dropped connection is the
  /// usual failure here, so it tries up to three times before giving up. A
  /// retry after a lost response can extend twice; the server caps the timer,
  /// so the worst case is a little more hint time.
  Future<bool> extendReveal({
    required String roundId,
    required int seconds,
    Future<void> Function(Duration) wait = Future<void>.delayed,
  }) async {
    for (var attempt = 0; ; attempt++) {
      final result = await _repository.extendLocalRoleReveal(
        roundId: roundId,
        seconds: seconds.clamp(5, 300).toInt(),
      );
      if (result.isRight()) return true;
      if (attempt >= retryDelays.length || isClosed) return false;
      await wait(retryDelays[attempt]);
    }
  }

  void clearSecrets() {
    if (!isClosed) emit(LocalRoleRevealInitial());
  }
}
