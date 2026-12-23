import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/features/cups/domain/entities/cup_summary.dart';
import 'package:guess_party/features/cups/domain/entities/room_cup.dart';
import 'package:guess_party/features/cups/domain/repositories/cups_repository.dart';

class RoomCupState extends Equatable {
  const RoomCupState({
    this.roomCup,
    this.choices,
    this.isLoadingChoices = false,
    this.choicesError,
    this.isSaving = false,
  });

  /// Null until the first answer, and after answers that failed before it.
  final RoomCup? roomCup;

  /// My running cups, for the host's picker. Null until loaded.
  final List<CupSummary>? choices;
  final bool isLoadingChoices;
  final AppErrorCode? choicesError;

  /// A choice is being saved.
  final bool isSaving;

  @override
  List<Object?> get props => [
    roomCup,
    choices,
    isLoadingChoices,
    choicesError,
    isSaving,
  ];
}

/// Waiting room (Online Mode): the cup this room plays for. Everything is
/// optional for the game: a failure keeps what is known, or shows nothing.
class RoomCupCubit extends Cubit<RoomCupState> {
  RoomCupCubit({
    required CupsRepository repository,
    required this.roomId,
    AnalyticsService analytics = const NoopAnalyticsService(),
  }) : _repository = repository,
       _analytics = analytics,
       super(const RoomCupState());

  final CupsRepository _repository;
  final AnalyticsService _analytics;
  final String roomId;

  int _loadVersion = 0;
  int _choicesVersion = 0;

  RoomCupState _copy({
    RoomCup? roomCup,
    List<CupSummary>? choices,
    bool? isLoadingChoices,
    Object? choicesError = _keep,
    bool? isSaving,
  }) => RoomCupState(
    roomCup: roomCup ?? state.roomCup,
    choices: choices ?? state.choices,
    isLoadingChoices: isLoadingChoices ?? state.isLoadingChoices,
    choicesError: identical(choicesError, _keep)
        ? state.choicesError
        : choicesError as AppErrorCode?,
    isSaving: isSaving ?? state.isSaving,
  );

  /// When the screen opens and when the players change. Silent on failure.
  Future<void> load() async {
    if (isClosed) return;
    final version = ++_loadVersion;
    final result = await _repository.getRoomCup(roomId);
    if (isClosed || version != _loadVersion) return;
    result.fold((_) {}, (roomCup) => emit(_copy(roomCup: roomCup)));
  }

  /// The host's running cups. Keeps the last list while it refreshes.
  Future<void> loadChoices() async {
    if (isClosed) return;
    final version = ++_choicesVersion;
    emit(_copy(isLoadingChoices: true));

    final result = await _repository.getMyCups();
    if (isClosed || version != _choicesVersion) return;
    emit(
      result.fold(
        (failure) => _copy(isLoadingChoices: false, choicesError: failure.code),
        (cups) => _copy(
          choices: List.unmodifiable(cups.running),
          isLoadingChoices: false,
          choicesError: null,
        ),
      ),
    );
  }

  /// The host picks [cupId], or clears the choice with null. Null on success.
  Future<AppErrorCode?> choose(String? cupId) async {
    final error = await _save(cupId);
    if (error == null && cupId != null && !isClosed) {
      _analytics.track(const CupRoomChosenEvent());
    }
    return error;
  }

  /// "Play again": the new room gets the cup of the old one, once. Silent when
  /// it fails; the room is then simply read as it is.
  Future<void> keep(String cupId) async {
    final error = await _save(cupId);
    if (error != null && !isClosed) await load();
  }

  Future<AppErrorCode?> _save(String? cupId) async {
    if (isClosed || state.isSaving) return AppErrorCode.duplicateAction;
    emit(_copy(isSaving: true));

    final result = await _repository.setRoomCup(roomId: roomId, cupId: cupId);
    if (isClosed) return result.fold((failure) => failure.code, (_) => null);
    // A read that started before this write may carry the old cup.
    ++_loadVersion;
    return result.fold(
      (failure) {
        emit(_copy(isSaving: false));
        return failure.code;
      },
      (roomCup) {
        emit(_copy(roomCup: roomCup, isSaving: false));
        return null;
      },
    );
  }
}

const Object _keep = Object();
