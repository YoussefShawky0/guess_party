import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/features/cups/domain/entities/cup_detail.dart';
import 'package:guess_party/features/cups/domain/repositories/cups_repository.dart';

class CupState extends Equatable {
  const CupState({
    this.cup,
    this.isLoading = false,
    this.loadError,
    this.isLeaving = false,
  });

  /// Last known cup; kept while refreshing and after a failed refresh.
  final CupDetail? cup;
  final bool isLoading;
  final AppErrorCode? loadError;
  final bool isLeaving;

  @override
  List<Object?> get props => [cup, isLoading, loadError, isLeaving];
}

/// `/cups/:cupId`: one cup with its standings.
class CupCubit extends Cubit<CupState> {
  CupCubit({
    required CupsRepository repository,
    required this.cupId,
    AnalyticsService analytics = const NoopAnalyticsService(),
  }) : _repository = repository,
       _analytics = analytics,
       super(const CupState());

  final CupsRepository _repository;
  final AnalyticsService _analytics;
  final String cupId;

  int _loadVersion = 0;

  /// Once per opened screen, not per reload.
  void trackViewed() => _analytics.track(const CupViewedEvent());

  Future<void> load() async {
    if (isClosed) return;
    final version = ++_loadVersion;
    emit(CupState(cup: state.cup, isLoading: true, isLeaving: state.isLeaving));

    final result = await _repository.getCup(cupId);
    if (isClosed || version != _loadVersion) return;
    emit(
      CupState(
        cup: result.fold((_) => state.cup, (cup) => cup),
        loadError: result.fold((failure) => failure.code, (_) => null),
        isLeaving: state.isLeaving,
      ),
    );
  }

  /// Null on success. Results stay; leaving only ends access and future games.
  Future<AppErrorCode?> leave() async {
    if (isClosed || state.isLeaving) return AppErrorCode.duplicateAction;
    emit(
      CupState(
        cup: state.cup,
        isLoading: state.isLoading,
        loadError: state.loadError,
        isLeaving: true,
      ),
    );

    final result = await _repository.leaveCup(cupId);
    final error = result.fold((failure) => failure.code, (_) => null);
    if (isClosed) return error;
    // A load that started before leaving would show a cup I am no longer in.
    if (error == null) ++_loadVersion;
    emit(
      CupState(
        cup: state.cup,
        isLoading: error == null ? false : state.isLoading,
        loadError: state.loadError,
      ),
    );
    return error;
  }
}
