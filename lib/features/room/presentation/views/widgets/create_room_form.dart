import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:guess_party/core/constants/game_constants.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/services/room_query_service.dart';
import 'package:guess_party/features/room/domain/entities/rematch_seed.dart';
import 'package:guess_party/features/room/domain/room_setup.dart';

import 'category_picker.dart';
import 'create_room_draft.dart';

/// Picks the category of "Surprise us" out of the active ones.
typedef SurprisePicker =
    String Function(Iterable<String> active, {String? except});

/// How long the saved setup may take before the form uses its defaults.
const _savedSetupTimeout = Duration(seconds: 1);

/// Everything the Create Room form remembers apart from what is on screen:
/// the mode and its drafts, the category, the saved setup and the category
/// list. It never touches a BuildContext: the view shows messages and
/// navigates. Once disposed it ignores late answers and does not notify.
class CreateRoomForm extends ChangeNotifier {
  CreateRoomForm({
    required this.roomQueryService,
    required this.setupStore,
    required this.pickSurprise,
    this.userId,
    this.rematch,
  }) : _mode = rematch?.gameMode ?? GameConstants.gameModeOnline {
    final seed = rematch;
    if (seed != null) {
      // Rematch values win over whatever was saved.
      _drafts[_mode] = CreateRoomDraft.fromSeed(seed);
      _category = seed.category;
      _exceptCategory = seed.category;
      _moreOpen = draft.maxPlayers != RoomSetupLimits.maxPlayers;
      _setupReady = true;
    } else if (userId == null) {
      _setupReady = true;
    }
  }

  final RoomQueryService roomQueryService;
  final RoomSetupStore setupStore;
  final SurprisePicker pickSurprise;

  /// Whose saved setup to load and save. Null remembers nothing.
  final String? userId;
  final RematchSeed? rematch;

  final Map<String, CreateRoomDraft> _drafts = {
    GameConstants.gameModeOnline: CreateRoomDraft(),
    GameConstants.gameModeLocal: CreateRoomDraft(),
  };
  String _mode;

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
  Map<String, RoomCategory> _categories = {};
  AppErrorCode? _categoriesFailure;

  CreateRoomSubmission? _submitted;
  bool _disposed = false;

  String get mode => _mode;
  bool get isShared => _mode == GameConstants.gameModeLocal;
  CreateRoomDraft get draft => _drafts[_mode]!;
  String? get category => _category;
  bool get moreOpen => _moreOpen;
  int get step => _step;
  bool get setupReady => _setupReady;
  SavedRoomSetup get saved => _saved;
  bool get groupHidden => _groupHidden;
  CategoriesStatus get categoriesStatus => _categoriesStatus;
  Map<String, RoomCategory> get categories => _categories;

  /// Why the last category load failed. Stays until a load works.
  AppErrorCode? get categoriesFailure => _categoriesFailure;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  /// Loads what this phone remembers. Does nothing for a rematch or without
  /// a user: those were ready from the start.
  Future<void> loadSavedSetup() async {
    final id = userId;
    if (rematch != null || id == null) return;
    var saved = const SavedRoomSetup();
    try {
      saved = await setupStore.load(id).timeout(_savedSetupTimeout);
    } catch (_) {
      // A slow or broken store means the defaults.
    }
    if (_disposed) return;
    _saved = saved;
    final online = saved.online;
    final local = saved.local;
    if (online != null) {
      _drafts[GameConstants.gameModeOnline] = CreateRoomDraft.fromSaved(online);
    }
    if (local != null) {
      _drafts[GameConstants.gameModeLocal] = CreateRoomDraft.fromSaved(local);
    }
    final lastMode = saved.lastMode;
    if (lastMode == GameConstants.gameModeOnline ||
        lastMode == GameConstants.gameModeLocal) {
      _mode = lastMode!;
    }
    _exceptCategory = saved.lastCategory;
    _category = draft.category;
    _moreOpen = draft.maxPlayers != RoomSetupLimits.maxPlayers;
    _setupReady = true;
    _reconcileCategories();
    _changed();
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

  /// Loads the active categories. Returns the reason when it failed while the
  /// form is still alive, so the view can say so; null otherwise.
  Future<AppErrorCode?> loadCategories() async {
    try {
      final fetched = await roomQueryService.getActiveCategories();
      if (_disposed) return null;
      _categories = {for (final category in fetched) category.key: category};
      _categoriesFailure = null;
      _categoriesStatus = fetched.isEmpty
          ? CategoriesStatus.empty
          : CategoriesStatus.ready;
      _reconcileCategories();
      _changed();
      return null;
    } catch (e) {
      if (_disposed) return null;
      final code = appErrorCodeFrom(e);
      _categoriesFailure = code;
      _categoriesStatus = CategoriesStatus.failed;
      _changed();
      return code;
    }
  }

  /// Shows the spinner again before a retry.
  void markCategoriesLoading() {
    _categoriesStatus = CategoriesStatus.loading;
    _changed();
  }

  void setMode(String mode) {
    if (mode == _mode) return;
    _mode = mode;
    if (!_categoryTouched) _category = draft.category;
    if (draft.maxPlayers != RoomSetupLimits.maxPlayers) _moreOpen = true;
    _changed();
  }

  void setCategory(String? key) {
    _category = key;
    _categoryTouched = true;
    _surpriseResolved = null;
    _changed();
  }

  void setRounds(int value) {
    draft.rounds = value;
    _changed();
  }

  void setHintSeconds(int value) {
    draft.hintSeconds = value;
    _changed();
  }

  void setMaxPlayers(int value) {
    draft.maxPlayers = value;
    _changed();
  }

  void toggleMore() {
    _moreOpen = !_moreOpen;
    _changed();
  }

  void goToStep(int step) {
    _step = step;
    _changed();
  }

  /// Hides the saved group card and forgets the group on this phone.
  void forgetGroup() {
    _groupHidden = true;
    _changed();
    final id = userId;
    if (id == null) return;
    _ignoringErrors(() => setupStore.forgetGroup(id));
  }

  /// Saving is a courtesy: it must never get in the way or surface an error.
  void _ignoringErrors(Future<void> Function() action) {
    try {
      unawaited(action().catchError((Object _) {}));
    } catch (_) {
      // Ignored on purpose.
    }
  }

  /// Fixes what is about to be sent and keeps it for [roomCreated]. Null while
  /// the categories are not ready. [names] and [avatarIds] are the
  /// Shared-Device table, ignored in Online Mode.
  CreateRoomSubmission? submit({
    required List<String> names,
    required List<String> avatarIds,
  }) {
    if (_categoriesStatus != CategoriesStatus.ready) return null;
    final category =
        _category ??
        (_surpriseResolved ??= pickSurprise(
          _categories.keys,
          except: _exceptCategory,
        ));
    final draft = this.draft;
    return _submitted = CreateRoomSubmission(
      mode: _mode,
      settings: RoomSettings(
        category: _category,
        rounds: draft.rounds,
        hintSeconds: draft.hintSeconds,
        maxPlayers: draft.maxPlayers,
      ),
      playedCategory: category,
      group: isShared
          ? LocalGroup(names: names, avatarIds: List<String?>.of(avatarIds))
          : null,
    );
  }

  /// The room exists: remembers the setup and returns the mode that was sent,
  /// whatever is selected by now.
  String roomCreated() {
    final submitted = _submitted;
    _surpriseResolved = null;
    _persist(submitted);
    return submitted?.mode ?? _mode;
  }

  void _persist(CreateRoomSubmission? submitted) {
    final id = userId;
    if (id == null || submitted == null) return;
    _ignoringErrors(
      () => setupStore.saveCreated(
        id,
        mode: submitted.mode,
        settings: submitted.settings,
        playedCategory: submitted.playedCategory,
        group: submitted.group,
      ),
    );
  }
}
