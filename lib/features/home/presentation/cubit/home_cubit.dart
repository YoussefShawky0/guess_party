import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/features/home/domain/entities/user_info.dart';
import 'package:guess_party/features/home/domain/repositories/home_repository.dart';
import 'package:guess_party/features/home/presentation/cubit/home_state.dart';

class HomeCubit extends Cubit<HomeState> {
  final HomeRepository _repository;

  HomeCubit({required HomeRepository repository})
    : _repository = repository,
      super(HomeInitial());

  /// What the server is known to have. A failed save puts this back, never a
  /// value taken from before some other save started.
  String? _confirmedAvatarId;

  /// Saves go out one at a time, in the order they were asked for.
  Future<void> _lastSave = Future<void>.value();
  int _savesInFlight = 0;
  int _saveSeq = 0;

  /// True while any avatar save has not finished.
  bool get isSavingAvatar => _savesInFlight > 0;

  Future<void> loadUserInfo() async {
    if (isClosed) return;
    emit(HomeLoading());

    final result = await _repository.getCurrentUser();

    if (isClosed) return;

    result.fold((failure) => emit(HomeError(code: failure.code)), (userInfo) {
      _confirmedAvatarId = userInfo.avatarId;
      emit(HomeLoaded(userInfo: userInfo));
    });
  }

  /// Re-reads the account (e.g. after the secure-account page) without a
  /// loading state. Failures are ignored: the screen keeps what it shows.
  ///
  /// An avatar save that is running, or started meanwhile, keeps the shown
  /// avatar; every other field is still applied.
  Future<void> refreshUserInfo() async {
    final before = state;
    if (isClosed || before is! HomeLoaded) return;
    final seq = _saveSeq;

    final result = await _repository.getCurrentUser();

    final now = state;
    if (isClosed || now is! HomeLoaded) return;
    final fresh = result.fold<UserInfo?>((_) => null, (info) => info);
    if (fresh == null || fresh.id != now.userInfo.id) return;

    final saving = isSavingAvatar || seq != _saveSeq;
    if (!saving) _confirmedAvatarId = fresh.avatarId;
    // No failure flag: a refresh must not repeat an old snack bar.
    emit(
      HomeLoaded(
        userInfo: saving ? fresh.withAvatar(now.userInfo.avatarId) : fresh,
      ),
    );
  }

  /// Shows [avatarId] right away and saves it; puts the saved avatar back
  /// (with [HomeLoaded.avatarSaveFailed]) when saving fails. With [quiet] the
  /// failure only puts it back and raises no flag.
  ///
  /// A choice made while this save runs always wins: a failure here never
  /// touches an avatar that is no longer the one this call showed.
  ///
  /// Returns true when [avatarId] is saved.
  Future<bool> changeAvatar(String avatarId, {bool quiet = false}) async {
    final current = state;
    if (isClosed || current is! HomeLoaded) return false;
    final previous = current.userInfo;
    if (previous.avatarId == avatarId) return true;
    final accountId = previous.id;

    _savesInFlight++;
    // Which call is the newest, whatever avatar it asked for.
    final mySeq = ++_saveSeq;
    emit(HomeLoaded(userInfo: previous.withAvatar(avatarId)));

    final turn = _lastSave;
    final done = Completer<void>();
    _lastSave = done.future;
    final bool saved;
    try {
      await turn;
      // Never save for an account that is no longer the one on screen.
      final now = state;
      // A reload of the same account (HomeLoading) still saves.
      final sameAccount =
          !isClosed &&
          now is! HomeSignedOut &&
          !(now is HomeLoaded && now.userInfo.id != accountId);
      final result = sameAccount
          ? await _repository.updateAvatar(avatarId)
          : null;
      saved = result?.isRight() ?? false;
    } finally {
      _savesInFlight--;
      done.complete();
    }

    if (saved) _confirmedAvatarId = avatarId;
    final after = state;
    if (isClosed || after is! HomeLoaded) return saved;
    if (saved) return true;

    // Only undo what this call did. Another account, or any newer pick (even
    // of the same avatar), stays.
    if (after.userInfo.id == accountId && mySeq == _saveSeq) {
      emit(
        HomeLoaded(
          userInfo: after.userInfo.withAvatar(_confirmedAvatarId),
          avatarSaveFailed: !quiet,
        ),
      );
    }
    return false;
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
