import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/constants/game_constants.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/room_query_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/features/room/domain/entities/rematch_seed.dart';
import 'package:guess_party/features/room/domain/local_roster.dart';
import 'package:guess_party/features/room/domain/room_setup.dart';
import 'package:guess_party/features/room/domain/surprise_category.dart';
import 'package:guess_party/features/room/presentation/cubit/room_cubit.dart';
import 'package:guess_party/features/season/presentation/cubit/season_cubit.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/widgets/error_snackbar.dart';

import 'widgets/category_catalog.dart';
import 'widgets/create_room_bottom_bar.dart';
import 'widgets/create_room_form.dart';
import 'widgets/create_room_sender.dart';
import 'widgets/create_room_step_one.dart';
import 'widgets/create_room_step_two_page.dart';
import 'widgets/roster_bottom_bar.dart';
import 'widgets/roster_controller.dart';

export 'widgets/create_room_form.dart' show SurprisePicker;

/// Judges the typed names of a Shared-Device table, one entry per row.
typedef RosterChecker = LocalRosterCheck Function(List<String> names);

class CreateRoomView extends StatefulWidget {
  final String username;
  final RoomQueryService roomQueryService;

  /// Settings of the finished room when opened from "Play Again".
  final RematchSeed? rematch;

  /// Avatar packs bought on this phone work for every Shared-Device seat.
  final StoreService storeService;

  /// Whose saved setup to load and save. Null remembers nothing.
  final String? userId;

  /// Where the last setup and group are kept on this phone.
  final RoomSetupStore setupStore;

  /// Injected so that the form can be tested apart from the real rules.
  final RosterChecker checkRoster;
  final SurprisePicker pickSurprise;

  const CreateRoomView({
    super.key,
    required this.username,
    required this.roomQueryService,
    this.rematch,
    this.storeService = const DisabledStoreService(),
    this.userId,
    this.setupStore = const DisabledRoomSetupStore(),
    this.checkRoster = checkLocalRoster,
    this.pickSurprise = pickSurpriseCategory,
  });

  @override
  State<CreateRoomView> createState() => _CreateRoomViewState();
}

class _CreateRoomViewState extends State<CreateRoomView> {
  late final RosterController _roster;
  late final CreateRoomForm _form;

  @override
  void initState() {
    super.initState();
    final seed = widget.rematch;
    _roster = RosterController(
      names: seed?.localNames ?? const [],
      avatarIds: seed?.localAvatarIds ?? const [],
    )..addListener(_onFormChanged);
    _form = CreateRoomForm(
      roomQueryService: widget.roomQueryService,
      setupStore: widget.setupStore,
      pickSurprise: widget.pickSurprise,
      userId: widget.userId,
      rematch: seed,
    )..addListener(_onFormChanged);
    unawaited(_form.loadSavedSetup());
    unawaited(_form.loadCategories());
  }

  @override
  void dispose() {
    _form
      ..removeListener(_onFormChanged)
      ..dispose();
    _roster
      ..removeListener(_onFormChanged)
      ..dispose();
    super.dispose();
  }

  void _onFormChanged() {
    if (mounted) setState(() {});
  }

  String? _failureMessage() {
    final code = _form.categoriesFailure;
    if (code == null) return null;
    return code == AppErrorCode.network
        ? context.l10n.noInternet
        : context.l10n.categoriesLoadFailed;
  }

  void _retryCategories() {
    if (_form.categoriesStatus == CategoriesStatus.loading) return;
    _form.markCategoriesLoading();
    unawaited(_form.loadCategories());
  }

  void _goToStepTwo() {
    FocusManager.instance.primaryFocus?.unfocus();
    _form.goToStep(2);
  }

  void _backToStepOne() {
    FocusManager.instance.primaryFocus?.unfocus();
    _form.goToStep(1);
  }

  void _useSavedGroup(LocalGroup group) {
    _roster.fill(
      group,
      canUse: widget.storeService.current.canUseAvatar,
      canUseOwn: context.read<SeasonCubit?>()?.ownsAvatar ?? (_) => false,
    );
  }

  void _submit() {
    if (_form.categoriesStatus != CategoriesStatus.ready) return;
    final isShared = _form.isShared;
    if (isShared && !widget.checkRoster(_roster.allNames).isReady) {
      _roster.markAttempted();
      return;
    }

    final submission = _form.submit(
      names: isShared ? _roster.names : const <String>[],
      avatarIds: isShared ? _roster.avatarIds : const <String>[],
    );
    if (submission == null) return;
    sendCreateRoom(
      context.read<RoomCubit>(),
      submission: submission,
      profileUsername: widget.username,
      seed: widget.rematch,
    );
  }

  void _onRoomState(BuildContext context, RoomState state) {
    if (state is RoomWithPlayerCreated) {
      final mode = _form.roomCreated();
      if (mode == GameConstants.gameModeLocal) {
        context.read<RoomCubit>().startGameSession(state.room.id);
        context.go(AppRoutes.roomCountdown(state.room.id));
      } else {
        // "Play again" hands the cup of the old room on; the waiting
        // room sets it (and may fail) so that nothing here waits for it.
        context.go(
          AppRoutes.roomWaiting(state.room.id),
          extra: widget.rematch?.cupId,
        );
      }
    } else if (state is RoomError) {
      ErrorSnackBar.show(
        context,
        localizedErrorMessage(context.l10n, state.code),
      );
    }
  }

  void _ignoreBack() {}

  /// Leaves the form. "Play again" arrives with `go`, so there may be nothing
  /// to pop.
  void _leave() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RoomCubit, RoomState>(
      listener: _onRoomState,
      builder: (context, state) {
        final loading = state is RoomLoading;
        final inStepTwo = _form.step == 2 && _form.isShared;

        return PopScope(
          canPop: !inStepTwo && !loading,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && inStepTwo && !loading) _backToStepOne();
          },
          child: Scaffold(
            backgroundColor: AppColors.of(context).background,
            body: inStepTwo
                ? _stepTwoPage(context, loading)
                : _stepOne(loading),
            // In this slot, not in the body: messages then show above the
            // pinned button instead of on top of it.
            bottomNavigationBar: Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: _bottomBar(context, loading, inStepTwo),
            ),
          ),
        );
      },
    );
  }

  Widget _stepOne(bool loading) {
    return CreateRoomStepOne(
      form: _form,
      isRematch: widget.rematch != null,
      enabled: !loading,
      onBack: loading ? _ignoreBack : _leave,
      onRetryCategories: _retryCategories,
      failureMessage: _failureMessage(),
    );
  }

  Widget _stepTwoPage(BuildContext context, bool loading) {
    return CreateRoomStepTwoPage(
      onBack: loading ? _ignoreBack : _backToStepOne,
      roster: _roster,
      check: widget.checkRoster(_roster.allNames),
      storeService: widget.storeService,
      enabled: !loading,
      savedGroup: _form.saved.group,
      offerGroup: widget.rematch == null && !_form.groupHidden,
      onUseGroup: _useSavedGroup,
      onForgetGroup: _form.forgetGroup,
    );
  }

  Widget _bottomBar(BuildContext context, bool loading, bool inStepTwo) {
    if (inStepTwo) {
      return RosterBottomBar(
        roster: _roster,
        check: widget.checkRoster(_roster.allNames),
        loading: loading,
        onStart: _submit,
      );
    }
    return CreateRoomBottomBar(
      isShared: _form.isShared,
      setupReady: _form.setupReady,
      categoriesStatus: _form.categoriesStatus,
      loading: loading,
      onNext: _goToStepTwo,
      onCreate: _submit,
    );
  }
}
