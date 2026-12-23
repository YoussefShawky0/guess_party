import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/features/home/domain/repositories/home_repository.dart';
import 'package:guess_party/features/home/presentation/cubit/home_state.dart';

class HomeCubit extends Cubit<HomeState> {
  final HomeRepository _repository;

  HomeCubit({required HomeRepository repository})
    : _repository = repository,
      super(HomeInitial());

  Future<void> loadUserInfo() async {
    if (isClosed) return;
    emit(HomeLoading());

    final result = await _repository.getCurrentUser();

    if (isClosed) return;

    result.fold(
      (failure) => emit(HomeError(code: failure.code)),
      (userInfo) => emit(HomeLoaded(userInfo: userInfo)),
    );
  }

  /// Shows [avatarId] right away and saves it; puts the previous avatar back
  /// (with [HomeLoaded.avatarSaveFailed]) when saving fails. With [quiet] the
  /// failure only puts the previous avatar back and raises no flag.
  Future<void> changeAvatar(String avatarId, {bool quiet = false}) async {
    final current = state;
    if (isClosed || current is! HomeLoaded) return;
    final previous = current.userInfo;
    if (previous.avatarId == avatarId) return;

    emit(HomeLoaded(userInfo: previous.withAvatar(avatarId)));

    final result = await _repository.updateAvatar(avatarId);

    if (isClosed || state is! HomeLoaded) return;

    result.fold(
      (_) => emit(HomeLoaded(userInfo: previous, avatarSaveFailed: !quiet)),
      (_) {},
    );
  }

  Future<void> signOutUser() async {
    if (isClosed) return;
    final result = await _repository.signOut();

    if (isClosed) return;

    result.fold(
      (failure) => emit(HomeError(code: failure.code)),
      (_) => emit(HomeSignedOut()),
    );
  }
}
