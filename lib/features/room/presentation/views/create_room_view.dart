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
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/page_header.dart';
import 'package:guess_party/shared/widgets/error_snackbar.dart';

import 'widgets/category_picker.dart';
import 'widgets/create_room_bottom_bar.dart';
import 'widgets/create_room_draft.dart';
import 'widgets/create_room_form.dart';
import 'widgets/create_room_step_one.dart';
import 'widgets/create_room_step_two.dart';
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

  /// Closes the "could not load categories" message. It stays up while this
  /// screen is open (it holds the only Retry) and must not outlive it.
  VoidCallback? _closeLoadError;

  CreateRoomDraft get _draft => _form.draft;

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
    unawaited(_loadCategories());
  }

  @override
  void dispose() {
    _closeLoadError?.call();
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

  String _failureMessage(AppErrorCode? code) {
    return code == AppErrorCode.network
        ? context.l10n.noInternet
        : context.l10n.categoriesLoadFailed;
  }

  Future<void> _loadCategories() async {
    final failure = await _form.loadCategories();
    if (!mounted || failure == null) return;
    _closeLoadError?.call();
    final loadError = ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        persist: true,
        content: Text(_failureMessage(failure)),
        action: SnackBarAction(
          label: context.l10n.retry,
          onPressed: _retryCategories,
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
    _closeLoadError = loadError.close;
    unawaited(
      loadError.closed.then((_) {
        if (_closeLoadError == loadError.close) _closeLoadError = null;
      }),
    );
  }

  void _retryCategories() {
    if (!mounted || _form.categoriesStatus == CategoriesStatus.loading) return;
    _closeLoadError?.call();
    _form.markCategoriesLoading();
    unawaited(_loadCategories());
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
    _roster.fill(group, canUse: widget.storeService.current.canUseAvatar);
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
    final settings = submission.settings;
    final group = submission.group;
    final maxPlayers = group?.names.length ?? settings.maxPlayers;

    final cubit = context.read<RoomCubit>();
    final seed = widget.rematch;
    if (seed != null) {
      cubit.createRematch(
        seed: seed,
        category: submission.playedCategory,
        maxRounds: settings.rounds,
        maxPlayers: maxPlayers,
        roundDuration: settings.hintSeconds,
        username: widget.username,
        localPlayerAvatarIds: group?.avatarIds,
        localPlayerNames: group?.names,
      );
      return;
    }
    cubit.createNewRoom(
      category: submission.playedCategory,
      maxRounds: settings.rounds,
      username: widget.username,
      maxPlayers: maxPlayers,
      roundDuration: settings.hintSeconds,
      gameMode: submission.mode,
      localPlayerAvatarIds: group?.avatarIds,
      localPlayerNames: group?.names,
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
        final l10n = context.l10n;

        return PopScope(
          canPop: !inStepTwo && !loading,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && inStepTwo && !loading) _backToStepOne();
          },
          child: Scaffold(
            backgroundColor: AppColors.of(context).background,
            body: SafeArea(
              bottom: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: Column(
                    children: [
                      PageHeader(
                        key: inStepTwo ? const Key('roster-back') : null,
                        title: inStepTwo
                            ? l10n.whoPlaysTitle
                            : widget.rematch != null
                            ? l10n.playAgain
                            : l10n.createRoom,
                        onBack: loading
                            ? _ignoreBack
                            : inStepTwo
                            ? _backToStepOne
                            : _leave,
                      ),
                      Expanded(child: _scrollArea(context, loading, inStepTwo)),
                    ],
                  ),
                ),
              ),
            ),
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

  Widget _scrollArea(BuildContext context, bool loading, bool inStepTwo) {
    final Widget content;
    if (!_form.setupReady) {
      content = Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Center(
          child: Semantics(
            label: context.l10n.createBlockedSetup,
            child: const CircularProgressIndicator(
              key: Key('create-room-setup-loading'),
            ),
          ),
        ),
      );
    } else if (inStepTwo) {
      content = _stepTwo(context, loading);
    } else {
      content = CreateRoomStepOne(
        mode: _form.mode,
        modeLocked: widget.rematch != null,
        onModeChanged: _form.setMode,
        categoriesStatus: _form.categoriesStatus,
        categories: _form.categories,
        category: _form.category,
        onCategory: _form.setCategory,
        onRetryCategories: _retryCategories,
        categoriesFailure: _form.categoriesFailure == null
            ? null
            : _failureMessage(_form.categoriesFailure),
        rounds: _draft.rounds,
        onRounds: _form.setRounds,
        hintSeconds: _draft.hintSeconds,
        onHintSeconds: _form.setHintSeconds,
        maxPlayers: _draft.maxPlayers,
        onMaxPlayers: _form.setMaxPlayers,
        moreOpen: _form.moreOpen,
        onToggleMore: _form.toggleMore,
        enabled: !loading,
      );
    }

    return SingleChildScrollView(
      key: ValueKey('create-room-step-${_form.step}'),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
      child: content,
    );
  }

  Widget _stepTwo(BuildContext context, bool loading) {
    return CreateRoomStepTwo(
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
