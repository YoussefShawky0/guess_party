import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/constants/game_constants.dart';
import 'package:guess_party/core/design/game_tokens.dart';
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
import 'package:guess_party/shared/widgets/app_bar_title.dart';
import 'package:guess_party/shared/widgets/error_snackbar.dart';

import 'widgets/category_picker.dart';
import 'widgets/create_room_step_one.dart';
import 'widgets/roster_controller.dart';
import 'widgets/roster_step.dart';
import 'widgets/saved_group_card.dart';
import 'widgets/setup_bottom_bar.dart';

/// Judges the typed names of a Shared-Device table, one entry per row.
typedef RosterChecker = LocalRosterCheck Function(List<String> names);

/// Picks the category of "Surprise us" out of the active ones.
typedef SurprisePicker =
    String Function(Iterable<String> active, {String? except});

/// How long the saved setup may take before the form uses its defaults.
const _savedSetupTimeout = Duration(seconds: 1);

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

/// The settings of one mode while the form is open.
class _Draft {
  _Draft({
    this.rounds = GameConstants.defaultRounds,
    this.hintSeconds = GameConstants.hintPhaseDurationSeconds,
    this.maxPlayers = RoomSetupLimits.maxPlayers,
    this.category,
  });

  factory _Draft.fromSaved(RoomSettings saved) => _Draft(
    rounds: saved.rounds.clamp(
      RoomSetupLimits.minRounds,
      RoomSetupLimits.maxRounds,
    ),
    hintSeconds: RoomSetupLimits.hintSecondsOptions.contains(saved.hintSeconds)
        ? saved.hintSeconds
        : GameConstants.hintPhaseDurationSeconds,
    maxPlayers: saved.maxPlayers.clamp(
      RoomSetupLimits.minPlayers,
      RoomSetupLimits.maxPlayers,
    ),
    category: saved.category,
  );

  /// A rematch is handed on as it was, even when it is not among the options.
  factory _Draft.fromSeed(RematchSeed seed) => _Draft(
    rounds: seed.maxRounds,
    hintSeconds: seed.roundDuration,
    maxPlayers: seed.maxPlayers,
    category: seed.category,
  );

  int rounds;
  int hintSeconds;
  int maxPlayers;

  /// Null is "Surprise us".
  String? category;
}

/// What was sent, kept for when the room exists.
class _Submission {
  const _Submission({
    required this.mode,
    required this.settings,
    required this.playedCategory,
    this.group,
  });

  final String mode;
  final RoomSettings settings;
  final String playedCategory;
  final LocalGroup? group;
}

class _CreateRoomViewState extends State<CreateRoomView> {
  late final RosterController _roster;
  final Map<String, _Draft> _drafts = {
    GameConstants.gameModeOnline: _Draft(),
    GameConstants.gameModeLocal: _Draft(),
  };
  late String _mode;

  /// The category on screen, shared by both modes once the player chose one
  /// here. Null is "Surprise us".
  String? _category;
  bool _categoryTouched = false;

  /// What "Surprise us" turned into at the first Create. It stays the same on
  /// a retry (the cubit would otherwise open a second room) and is dropped
  /// after a success or when the player picks a tile.
  String? _surpriseResolved;

  /// The category played last: "Surprise us" avoids it.
  String? _exceptCategory;

  bool _moreOpen = false;
  int _step = 1;

  bool _setupReady = false;
  SavedRoomSetup _saved = const SavedRoomSetup();
  bool _groupHidden = false;

  CategoriesStatus _categoriesStatus = CategoriesStatus.loading;
  Map<String, String> _categories = {};
  String? _categoriesFailure;

  _Submission? _submitted;

  /// Closes the "could not load categories" message. It stays up while this
  /// screen is open (it holds the only Retry) and must not outlive it.
  VoidCallback? _closeLoadError;

  _Draft get _draft => _drafts[_mode]!;
  bool get _isShared => _mode == GameConstants.gameModeLocal;

  @override
  void initState() {
    super.initState();
    final seed = widget.rematch;
    _mode = seed?.gameMode ?? GameConstants.gameModeOnline;
    _roster = RosterController(
      names: seed?.localNames ?? const [],
      avatarIds: seed?.localAvatarIds ?? const [],
    )..addListener(_onRosterChanged);

    if (seed != null) {
      // Rematch values win over whatever was saved.
      _drafts[_mode] = _Draft.fromSeed(seed);
      _category = seed.category;
      _exceptCategory = seed.category;
      _moreOpen = _draft.maxPlayers != RoomSetupLimits.maxPlayers;
      _setupReady = true;
    } else if (widget.userId == null) {
      _setupReady = true;
    } else {
      unawaited(_loadSaved(widget.userId!));
    }
    unawaited(_loadCategories());
  }

  @override
  void dispose() {
    _closeLoadError?.call();
    _roster
      ..removeListener(_onRosterChanged)
      ..dispose();
    super.dispose();
  }

  void _onRosterChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadSaved(String userId) async {
    var saved = const SavedRoomSetup();
    try {
      saved = await widget.setupStore.load(userId).timeout(_savedSetupTimeout);
    } catch (_) {
      // A slow or broken store means the defaults.
    }
    if (!mounted) return;
    setState(() {
      _saved = saved;
      final online = saved.online;
      final local = saved.local;
      if (online != null) {
        _drafts[GameConstants.gameModeOnline] = _Draft.fromSaved(online);
      }
      if (local != null) {
        _drafts[GameConstants.gameModeLocal] = _Draft.fromSaved(local);
      }
      final lastMode = saved.lastMode;
      if (lastMode == GameConstants.gameModeOnline ||
          lastMode == GameConstants.gameModeLocal) {
        _mode = lastMode!;
      }
      _exceptCategory = saved.lastCategory;
      _category = _draft.category;
      _moreOpen = _draft.maxPlayers != RoomSetupLimits.maxPlayers;
      _setupReady = true;
      _reconcileCategories();
    });
  }

  /// A remembered category that is no longer active becomes "Surprise us".
  void _reconcileCategories() {
    if (_categoriesStatus != CategoriesStatus.ready) return;
    for (final draft in _drafts.values) {
      if (draft.category != null && !_categories.containsKey(draft.category)) {
        draft.category = null;
      }
    }
    if (_category != null && !_categories.containsKey(_category)) {
      _category = null;
    }
    if (_surpriseResolved != null &&
        !_categories.containsKey(_surpriseResolved)) {
      _surpriseResolved = null;
    }
  }

  Future<void> _loadCategories() async {
    try {
      final fetched = await widget.roomQueryService.getActiveCategories();
      if (!mounted) return;
      setState(() {
        _categories = fetched;
        _categoriesFailure = null;
        _categoriesStatus = fetched.isEmpty
            ? CategoriesStatus.empty
            : CategoriesStatus.ready;
        _reconcileCategories();
      });
    } catch (e) {
      if (!mounted) return;
      final isNetworkError = appErrorCodeFrom(e) == AppErrorCode.network;
      final message = isNetworkError
          ? context.l10n.noInternet
          : context.l10n.categoriesLoadFailed;
      _closeLoadError?.call();
      final loadError = ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          persist: true,
          content: Text(message),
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
      setState(() {
        _categoriesFailure = message;
        _categoriesStatus = CategoriesStatus.failed;
      });
    }
  }

  void _retryCategories() {
    if (!mounted || _categoriesStatus == CategoriesStatus.loading) return;
    _closeLoadError?.call();
    setState(() => _categoriesStatus = CategoriesStatus.loading);
    unawaited(_loadCategories());
  }

  void _setMode(String mode) {
    if (mode == _mode) return;
    setState(() {
      _mode = mode;
      if (!_categoryTouched) _category = _draft.category;
      if (_draft.maxPlayers != RoomSetupLimits.maxPlayers) _moreOpen = true;
    });
  }

  void _setCategory(String? key) {
    setState(() {
      _category = key;
      _categoryTouched = true;
      _surpriseResolved = null;
    });
  }

  void _goToStepTwo() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _step = 2);
  }

  void _backToStepOne() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _step = 1);
  }

  void _useSavedGroup(LocalGroup group) {
    _roster.fill(group, canUse: widget.storeService.current.canUseAvatar);
  }

  void _forgetSavedGroup() {
    setState(() => _groupHidden = true);
    final userId = widget.userId;
    if (userId == null) return;
    _ignoringErrors(() => widget.setupStore.forgetGroup(userId));
  }

  /// Saving is a courtesy: it must never get in the way or surface an error.
  void _ignoringErrors(Future<void> Function() action) {
    try {
      unawaited(action().catchError((Object _) {}));
    } catch (_) {
      // Ignored on purpose.
    }
  }

  void _persist(_Submission? submitted) {
    final userId = widget.userId;
    if (userId == null || submitted == null) return;
    _ignoringErrors(
      () => widget.setupStore.saveCreated(
        userId,
        mode: submitted.mode,
        settings: submitted.settings,
        playedCategory: submitted.playedCategory,
        group: submitted.group,
      ),
    );
  }

  void _submit() {
    if (_categoriesStatus != CategoriesStatus.ready) return;
    final mode = _mode;
    final isShared = mode == GameConstants.gameModeLocal;
    if (isShared) {
      if (!widget.checkRoster(_roster.allNames).isReady) {
        _roster.markAttempted();
        return;
      }
    }

    final category =
        _category ??
        (_surpriseResolved ??= widget.pickSurprise(
          _categories.keys,
          except: _exceptCategory,
        ));
    final draft = _draft;
    final names = isShared ? _roster.names : const <String>[];
    final avatars = isShared ? _roster.avatarIds : const <String>[];
    final maxPlayers = isShared ? names.length : draft.maxPlayers;

    _submitted = _Submission(
      mode: mode,
      settings: RoomSettings(
        category: _category,
        rounds: draft.rounds,
        hintSeconds: draft.hintSeconds,
        maxPlayers: draft.maxPlayers,
      ),
      playedCategory: category,
      group: isShared
          ? LocalGroup(names: names, avatarIds: List<String?>.of(avatars))
          : null,
    );

    final cubit = context.read<RoomCubit>();
    final seed = widget.rematch;
    if (seed != null) {
      cubit.createRematch(
        seed: seed,
        category: category,
        maxRounds: draft.rounds,
        maxPlayers: maxPlayers,
        roundDuration: draft.hintSeconds,
        username: widget.username,
        localPlayerAvatarIds: isShared ? avatars : null,
        localPlayerNames: isShared ? names : null,
      );
      return;
    }
    cubit.createNewRoom(
      category: category,
      maxRounds: draft.rounds,
      username: widget.username,
      maxPlayers: maxPlayers,
      roundDuration: draft.hintSeconds,
      gameMode: mode,
      localPlayerAvatarIds: isShared ? avatars : null,
      localPlayerNames: isShared ? names : null,
    );
  }

  void _onRoomState(BuildContext context, RoomState state) {
    if (state is RoomWithPlayerCreated) {
      // The mode that was sent, whatever is selected by now.
      final submitted = _submitted;
      final mode = submitted?.mode ?? _mode;
      _surpriseResolved = null;
      _persist(submitted);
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

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RoomCubit, RoomState>(
      listener: _onRoomState,
      builder: (context, state) {
        final loading = state is RoomLoading;
        final inStepTwo = _step == 2 && _isShared;
        final l10n = context.l10n;
        final colors = AppColors.of(context);

        return PopScope(
          canPop: !inStepTwo && !loading,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && inStepTwo && !loading) _backToStepOne();
          },
          child: Scaffold(
            backgroundColor: colors.background,
            appBar: AppBar(
              backgroundColor: colors.surface,
              leading: inStepTwo
                  ? IconButton(
                      key: const Key('roster-back'),
                      icon: const BackButtonIcon(),
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).backButtonTooltip,
                      onPressed: loading ? null : _backToStepOne,
                    )
                  : null,
              title: AppBarTitle(
                title: inStepTwo
                    ? l10n.whoPlaysTitle
                    : widget.rematch != null
                    ? l10n.playAgain
                    : l10n.createRoom,
              ),
              centerTitle: true,
            ),
            body: _scrollArea(context, loading, inStepTwo),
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
    final tokens = GameTokens.of(context);
    final Widget content;
    if (!_setupReady) {
      content = Padding(
        padding: EdgeInsets.symmetric(vertical: tokens.spacing.xxl),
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
        mode: _mode,
        modeLocked: widget.rematch != null,
        onModeChanged: _setMode,
        categoriesStatus: _categoriesStatus,
        categories: _categories,
        category: _category,
        onCategory: _setCategory,
        onRetryCategories: _retryCategories,
        categoriesFailure: _categoriesFailure,
        rounds: _draft.rounds,
        onRounds: (value) => setState(() => _draft.rounds = value),
        hintSeconds: _draft.hintSeconds,
        onHintSeconds: (value) => setState(() => _draft.hintSeconds = value),
        maxPlayers: _draft.maxPlayers,
        onMaxPlayers: (value) => setState(() => _draft.maxPlayers = value),
        moreOpen: _moreOpen,
        onToggleMore: () => setState(() => _moreOpen = !_moreOpen),
        enabled: !loading,
      );
    }

    return SingleChildScrollView(
      key: ValueKey('create-room-step-$_step'),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.all(tokens.spacing.lg),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: content,
        ),
      ),
    );
  }

  Widget _stepTwo(BuildContext context, bool loading) {
    final tokens = GameTokens.of(context);
    final check = widget.checkRoster(_roster.allNames);
    final group = _saved.group;
    final showGroup =
        widget.rematch == null &&
        group != null &&
        group.names.isNotEmpty &&
        !_groupHidden &&
        _roster.allBlank;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showGroup) ...[
          SavedGroupCard(
            names: group.names,
            onUse: () => _useSavedGroup(group),
            onForget: _forgetSavedGroup,
          ),
          SizedBox(height: tokens.spacing.lg),
        ],
        RosterStep(
          roster: _roster,
          check: check,
          storeService: widget.storeService,
          enabled: !loading,
        ),
      ],
    );
  }

  Widget _bottomBar(BuildContext context, bool loading, bool inStepTwo) {
    final l10n = context.l10n;

    if (inStepTwo) {
      final check = widget.checkRoster(_roster.allNames);
      final ready = check.isReady;
      final reason = ready
          ? null
          : _roster.hasShownIssue(check)
          ? l10n.rosterFixNames
          : check.missingPlayers > 0
          ? l10n.rosterMissing(check.missingPlayers)
          : l10n.rosterFixNames;
      return SetupBottomBar(
        label: l10n.rosterStartGame,
        onPressed: ready && !loading ? _submit : null,
        onBlockedTap: loading ? null : _roster.markAttempted,
        disabledReason: reason,
        isLoading: loading,
      );
    }

    final blocked = !_setupReady
        ? l10n.createBlockedSetup
        : _categoriesStatus != CategoriesStatus.ready
        ? l10n.createBlockedCategories
        : null;
    final canGo = blocked == null && !loading;
    if (_isShared) {
      return SetupBottomBar(
        label: l10n.createNextWhoPlays,
        onPressed: canGo ? _goToStepTwo : null,
        disabledReason: blocked,
      );
    }
    return SetupBottomBar(
      label: l10n.createRoom,
      icon: const FaIcon(FontAwesomeIcons.plus),
      onPressed: canGo ? _submit : null,
      disabledReason: blocked,
      isLoading: loading,
    );
  }
}
