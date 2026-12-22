import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/features/cups/domain/entities/room_cup.dart';
import 'package:guess_party/features/cups/domain/repositories/cups_repository.dart';

class GameOverCupState extends Equatable {
  const GameOverCupState({this.roomCup});

  /// The last answer; null until there is one, and after a failure.
  final RoomCup? roomCup;

  @override
  List<Object?> get props => [roomCup];
}

/// Game Over (Online Mode): what the game just did for my cup.
///
/// Asking also records the results, and the room may be marked finished a
/// moment after this screen opens, so a cup with no result yet is asked again
/// after each of [retryDelays]. Everything else is silent: a failure shows
/// nothing and the buttons never wait for this.
class GameOverCupCubit extends Cubit<GameOverCupState> {
  GameOverCupCubit({
    required CupsRepository repository,
    required this.roomId,
    this.retryDelays = defaultRetryDelays,
  }) : _repository = repository,
       super(const GameOverCupState());

  static const defaultRetryDelays = [
    Duration(seconds: 1),
    Duration(seconds: 2),
    Duration(seconds: 4),
  ];

  final CupsRepository _repository;
  final String roomId;
  final List<Duration> retryDelays;

  bool _started = false;
  Timer? _timer;
  Completer<void>? _waiting;

  Future<void> load() async {
    if (isClosed || _started) return;
    _started = true;
    for (var attempt = 0; ; attempt++) {
      final result = await _repository.getRoomCup(roomId);
      if (isClosed) return;
      final roomCup = result.fold((_) => null, (answer) => answer);
      if (roomCup == null) return;
      emit(GameOverCupState(roomCup: roomCup));
      if (roomCup.cup == null ||
          roomCup.result != null ||
          attempt >= retryDelays.length) {
        return;
      }
      await _wait(retryDelays[attempt]);
      if (isClosed) return;
    }
  }

  Future<void> _wait(Duration delay) {
    final waiting = _waiting = Completer<void>();
    _timer = Timer(delay, waiting.complete);
    return waiting.future;
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    final waiting = _waiting;
    if (waiting != null && !waiting.isCompleted) waiting.complete();
    return super.close();
  }
}
