import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/features/cups/domain/entities/cup_summary.dart';
import 'package:guess_party/features/cups/domain/repositories/cups_repository.dart';

class CupsState extends Equatable {
  const CupsState({
    this.data,
    this.isLoading = false,
    this.loadError,
    this.isBusy = false,
  });

  /// Last known list; kept while refreshing and after a failed refresh.
  final MyCups? data;
  final bool isLoading;

  /// Set when the last load failed; cleared by the next load.
  final AppErrorCode? loadError;

  /// A cup is being created or joined.
  final bool isBusy;

  @override
  List<Object?> get props => [data, isLoading, loadError, isBusy];
}

/// `/cups`: my running and finished cups, creating one and joining by code.
class CupsCubit extends Cubit<CupsState> {
  CupsCubit({
    required CupsRepository repository,
    AnalyticsService analytics = const NoopAnalyticsService(),
  }) : _repository = repository,
       _analytics = analytics,
       super(const CupsState());

  final CupsRepository _repository;
  final AnalyticsService _analytics;

  int _loadVersion = 0;

  Future<void> load() async {
    if (isClosed) return;
    final version = ++_loadVersion;
    emit(CupsState(data: state.data, isLoading: true, isBusy: state.isBusy));

    final result = await _repository.getMyCups();
    if (isClosed || version != _loadVersion) return;
    emit(
      CupsState(
        data: result.fold((_) => state.data, (cups) => cups),
        loadError: result.fold((failure) => failure.code, (_) => null),
        isBusy: state.isBusy,
      ),
    );
  }

  /// The id of the new cup, or why not.
  ResultFuture<String> create(String name) =>
      _act(() => _repository.createCup(name), const CupCreatedEvent());

  /// The id of the cup, also when I was a member already.
  ResultFuture<String> join(String code) =>
      _act(() => _repository.joinCup(code), const CupJoinedEvent());

  ResultFuture<String> _act(
    ResultFuture<String> Function() call,
    AnalyticsEvent event,
  ) async {
    if (isClosed || state.isBusy) {
      return const Left(
        ServerFailure(
          'Cup action unavailable',
          code: AppErrorCode.duplicateAction,
        ),
      );
    }
    emit(
      CupsState(
        data: state.data,
        isLoading: state.isLoading,
        loadError: state.loadError,
        isBusy: true,
      ),
    );

    final result = await call();
    // The server did it even when the screen is gone.
    if (result.isRight()) _analytics.track(event);
    if (isClosed) return result;
    emit(
      CupsState(
        data: state.data,
        isLoading: state.isLoading,
        loadError: state.loadError,
      ),
    );
    if (result.isRight()) {
      // The list changed; the screen is refreshed in the background.
      load();
    }
    return result;
  }
}
