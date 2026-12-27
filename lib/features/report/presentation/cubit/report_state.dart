import 'package:equatable/equatable.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/features/report/domain/entities/report_category.dart';

enum ReportStep { actions, reasons, sent }

/// How the sheet ended, when it ends by itself.
enum ReportDone { muted, blocked }

class ReportState extends Equatable {
  const ReportState({
    this.step = ReportStep.actions,
    this.category,
    this.busy = false,
    this.error,
    this.done,
  });

  final ReportStep step;

  /// Nothing is chosen until the player picks a reason.
  final ReportCategory? category;
  final bool busy;
  final AppErrorCode? error;
  final ReportDone? done;

  ReportState copyWith({
    ReportStep? step,
    ReportCategory? category,
    bool? busy,
    AppErrorCode? error,
    bool clearError = false,
    ReportDone? done,
  }) => ReportState(
    step: step ?? this.step,
    category: category ?? this.category,
    busy: busy ?? this.busy,
    error: clearError ? null : error ?? this.error,
    done: done ?? this.done,
  );

  @override
  List<Object?> get props => [step, category, busy, error, done];
}
