import 'dart:ui' show VoidCallback;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/features/report/domain/entities/report_category.dart';
import 'package:guess_party/features/report/domain/repositories/report_repository.dart';
import 'package:guess_party/features/report/presentation/cubit/report_state.dart';

/// One open sheet about one player.
class ReportCubit extends Cubit<ReportState> {
  ReportCubit({
    required ReportRepository repository,
    required this.playerId,
    required Future<AppErrorCode?> Function() mute,
    required VoidCallback onBlocked,
    this.messageId,
  }) : _repository = repository,
       _mute = mute,
       _onBlocked = onBlocked,
       super(const ReportState());

  final ReportRepository _repository;
  final String playerId;
  final String? messageId;

  /// Null when the mute worked, else why it did not.
  final Future<AppErrorCode?> Function() _mute;

  /// Runs once the server confirmed the block, even if the sheet is gone by
  /// then: the block is real either way.
  final VoidCallback _onBlocked;

  void openReasons() => emit(state.copyWith(step: ReportStep.reasons));

  void closeReasons() =>
      emit(state.copyWith(step: ReportStep.actions, clearError: true));

  void select(ReportCategory category) {
    if (!state.busy) emit(state.copyWith(category: category, clearError: true));
  }

  Future<void> mute() async {
    if (state.busy) return;
    emit(state.copyWith(busy: true, clearError: true));
    final error = await _mute();
    if (isClosed) return;
    emit(
      error == null
          ? state.copyWith(busy: false, done: ReportDone.muted)
          : state.copyWith(busy: false, error: error),
    );
  }

  /// Keeps the chosen reason when it fails, so a retry is one tap.
  Future<void> send() async {
    final category = state.category;
    if (category == null || state.busy) return;
    emit(state.copyWith(busy: true, clearError: true));
    final result = await _repository.reportPlayer(
      playerId: playerId,
      category: category,
      messageId: messageId,
    );
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => state.copyWith(busy: false, error: _reportError(failure)),
        (_) => state.copyWith(busy: false, step: ReportStep.sent),
      ),
    );
  }

  Future<void> block() async {
    if (state.busy) return;
    emit(state.copyWith(busy: true, clearError: true));
    final result = await _repository.blockRoomPlayer(playerId);
    result.fold((_) {}, (_) => _onBlocked());
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => state.copyWith(busy: false, error: failure.code),
        (_) => state.copyWith(busy: false, done: ReportDone.blocked),
      ),
    );
  }

  AppErrorCode _reportError(Failure failure) =>
      failure.code == AppErrorCode.unknown
      ? AppErrorCode.reportFailed
      : failure.code;
}
