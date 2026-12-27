import 'package:flutter/material.dart';
import 'package:guess_party/features/room/domain/local_roster.dart';
import 'package:guess_party/features/room/domain/room_setup.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';

/// One seat of the Shared-Device table. Lives as long as the seat, so the
/// typed name and the avatar survive other seats coming and going.
class RosterRow {
  RosterRow._({
    required this.id,
    required this.defaultAvatar,
    required String name,
    required this.avatarId,
  }) : controller = TextEditingController(text: name),
       focusNode = FocusNode();

  /// Never reused: widgets key on it.
  final int id;
  final TextEditingController controller;
  final FocusNode focusNode;

  /// What this seat shows when nothing else was chosen.
  final String defaultAvatar;
  String avatarId;

  /// The player left this seat's field once: too short / too long may show.
  bool touched = false;

  String get name => controller.text.trim();

  void dispose() {
    controller.dispose();
    focusNode.dispose();
  }
}

/// The names and avatars of the Shared-Device table. Owned by the screen, not
/// by the step that shows it, so going back and forth never loses a name.
class RosterController extends ChangeNotifier {
  RosterController({
    List<String> names = const [],
    List<String?> avatarIds = const [],
  }) {
    final count = names.length.clamp(minRows, maxRows);
    for (var i = 0; i < count; i++) {
      _addRow(
        name: i < names.length ? names[i].trim() : '',
        avatarId: i < avatarIds.length ? avatarIds[i] : null,
      );
    }
  }

  static bool _never(String id) => false;

  static const minRows = RoomSetupLimits.minPlayers;
  static const maxRows = RoomSetupLimits.maxPlayers;

  final List<RosterRow> _rows = [];
  int _created = 0;
  bool _attempted = false;
  bool _disposed = false;

  List<RosterRow> get rows => List.unmodifiable(_rows);

  /// The problem of row [index] as the player may see it now. A duplicate
  /// shows at once; too short / too long wait until the player left the field
  /// or tried to start.
  LocalNameIssue? shownIssue(int index, LocalRosterCheck check) {
    if (index >= _rows.length || index >= check.issues.length) return null;
    final issue = check.issues[index];
    if (issue == LocalNameIssue.duplicate) return issue;
    return _rows[index].touched || _attempted ? issue : null;
  }

  bool hasShownIssue(LocalRosterCheck check) {
    for (var i = 0; i < _rows.length; i++) {
      if (shownIssue(i, check) != null) return true;
    }
    return false;
  }

  bool get canAdd => _rows.length < maxRows;
  bool get canRemove => _rows.length > minRows;
  bool get allBlank => _rows.every((row) => row.name.isEmpty);

  /// Distinct by default (7 is coprime with the 24 free avatars) so a fresh
  /// table never starts with two identical faces.
  static String defaultAvatarFor(int created) =>
      AvatarCatalog.freeIds[(created * 7) % AvatarCatalog.freeIds.length];

  /// Every row, blank ones too: the roster check reports per row.
  List<String> get allNames => [for (final row in _rows) row.name];

  /// The non-blank names, the first being the host.
  List<String> get names => [
    for (final row in _rows)
      if (row.name.isNotEmpty) row.name,
  ];

  /// Same order and length as [names].
  List<String> get avatarIds => [
    for (final row in _rows)
      if (row.name.isNotEmpty) row.avatarId,
  ];

  RosterRow _addRow({String name = '', String? avatarId}) {
    final created = _created++;
    final fallback = defaultAvatarFor(created);
    final row = RosterRow._(
      id: created,
      defaultAvatar: fallback,
      name: name,
      // A season avatar belongs to the account: only the first seat may
      // start with one.
      avatarId:
          AvatarCatalog.isValid(avatarId) &&
              (_rows.isEmpty || !AvatarCatalog.isSeason(avatarId))
          ? avatarId!
          : fallback,
    );
    row.controller.addListener(_changed);
    row.focusNode.addListener(() {
      if (!row.focusNode.hasFocus && !row.touched) {
        row.touched = true;
        _changed();
      }
    });
    _rows.add(row);
    return row;
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  RosterRow? addRow() {
    if (!canAdd) return null;
    final row = _addRow();
    notifyListeners();
    return row;
  }

  /// Removes [row] while more than [minRows] exist, otherwise only clears its
  /// name. Every other seat keeps its name and avatar.
  void removeOrClear(RosterRow row) {
    if (!_rows.contains(row)) return;
    if (!canRemove) {
      row.controller.clear();
      return;
    }
    _rows.remove(row);
    notifyListeners();
    // The field of this row may still be on screen for one more frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => row.dispose());
  }

  void setAvatar(RosterRow row, String id) {
    if (!_rows.contains(row) || row.avatarId == id) return;
    row.avatarId = id;
    notifyListeners();
  }

  void markAttempted() {
    if (_attempted) return;
    _attempted = true;
    notifyListeners();
  }

  /// Fills the table with a saved group. An avatar this phone may no longer
  /// use falls back to the seat's default. [canUseOwn] adds what only the
  /// account's own, first seat may wear.
  void fill(
    LocalGroup group, {
    required bool Function(String id) canUse,
    bool Function(String id) canUseOwn = _never,
  }) {
    final count = group.names.length.clamp(minRows, maxRows);
    while (_rows.length < count) {
      _addRow();
    }
    for (var i = 0; i < _rows.length; i++) {
      final row = _rows[i];
      if (i >= group.names.length) continue;
      final saved = i < group.avatarIds.length ? group.avatarIds[i] : null;
      row.avatarId =
          AvatarCatalog.isValid(saved) &&
              (canUse(saved!) || (i == 0 && canUseOwn(saved)))
          ? saved
          : row.defaultAvatar;
      row.controller.text = group.names[i];
    }
    notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }
}
