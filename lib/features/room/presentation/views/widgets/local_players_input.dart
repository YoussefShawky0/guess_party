import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/features/store/presentation/avatar_sheet_dependencies.dart';
import 'package:guess_party/features/store/presentation/views/widgets/locked_avatar_sheet.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/avatar_picker_sheet.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

class LocalPlayersInput extends StatefulWidget {
  final int maxPlayers;
  final ValueChanged<List<String>> onPlayersChanged;

  /// Avatar ids of the same players, in the same order as the names reported
  /// to [onPlayersChanged] (empty-name rows are dropped from both).
  final ValueChanged<List<String>>? onAvatarsChanged;

  /// Avatars to pre-fill, in field order (used by Play Again).
  final List<String?> initialAvatarIds;

  /// Names to pre-fill, in field order (used by Play Again).
  final List<String> initialNames;

  /// What this phone owns. Packs bought here work for every seat; defaults
  /// stay free. Read when a picker opens, so a fresh purchase counts.
  final StoreService storeService;

  /// Null: the app-wide one.
  final AnalyticsService? analytics;

  const LocalPlayersInput({
    super.key,
    required this.maxPlayers,
    required this.onPlayersChanged,
    this.onAvatarsChanged,
    this.initialAvatarIds = const [],
    this.initialNames = const [],
    this.storeService = const DisabledStoreService(),
    this.analytics,
  });

  @override
  State<LocalPlayersInput> createState() => _LocalPlayersInputState();
}

class _LocalPlayersInputState extends State<LocalPlayersInput> {
  final List<TextEditingController> _controllers = [];
  final List<String> _playerNames = [];
  final List<String> _avatarIds = [];

  /// Distinct by default (7 is coprime with the 24 avatars) so a fresh table
  /// never starts with two identical faces.
  static String _defaultAvatarFor(int index) =>
      AvatarCatalog.freeIds[(index * 7) % AvatarCatalog.freeIds.length];

  @override
  void initState() {
    super.initState();
    _initializeControllers(widget.maxPlayers);
    if (widget.initialNames.isNotEmpty) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) _notifyPlayersChanged();
      });
    }
  }

  @override
  void didUpdateWidget(LocalPlayersInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Handle maxPlayers change
    if (oldWidget.maxPlayers != widget.maxPlayers) {
      _handleMaxPlayersChange(oldWidget.maxPlayers, widget.maxPlayers);
    }
  }

  void _handleMaxPlayersChange(int oldMax, int newMax) {
    if (newMax > oldMax) {
      // Add more controllers
      for (int i = oldMax; i < newMax; i++) {
        final controller = TextEditingController();
        controller.addListener(() => _updatePlayerNames());
        _controllers.add(controller);
        _playerNames.add('');
        _avatarIds.add(_defaultAvatarFor(i));
      }
    } else if (newMax < oldMax) {
      // Remove extra controllers
      for (int i = oldMax - 1; i >= newMax; i--) {
        _controllers[i].dispose();
        _controllers.removeAt(i);
        _playerNames.removeAt(i);
        _avatarIds.removeAt(i);
      }
    }
    // Defer the callback to after the build phase
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {});
        _notifyPlayersChanged();
      }
    });
  }

  void _initializeControllers(int count) {
    // Clear existing controllers first
    for (var controller in _controllers) {
      controller.dispose();
    }
    _controllers.clear();
    _playerNames.clear();
    _avatarIds.clear();

    for (int i = 0; i < count; i++) {
      final initial = i < widget.initialNames.length
          ? widget.initialNames[i].trim()
          : '';
      final initialAvatar = i < widget.initialAvatarIds.length
          ? widget.initialAvatarIds[i]
          : null;
      _avatarIds.add(
        AvatarCatalog.isValid(initialAvatar)
            ? initialAvatar!
            : _defaultAvatarFor(i),
      );
      final controller = TextEditingController(text: initial);
      controller.addListener(() => _updatePlayerNames());
      _controllers.add(controller);
      _playerNames.add(initial);
    }
  }

  void _updatePlayerNames() {
    setState(() {
      for (int i = 0; i < _controllers.length; i++) {
        _playerNames[i] = _controllers[i].text.trim();
      }
    });
    _notifyPlayersChanged();
  }

  void _notifyPlayersChanged() {
    final names = <String>[];
    final avatars = <String>[];
    for (var i = 0; i < _controllers.length; i++) {
      final name = _controllers[i].text.trim();
      if (name.isEmpty) continue;
      names.add(name);
      avatars.add(_avatarIds[i]);
    }
    widget.onPlayersChanged(names);
    widget.onAvatarsChanged?.call(avatars);
  }

  Future<void> _pickAvatar(int index) async {
    final store = widget.storeService.current;
    final picked = await showAvatarPicker(
      context,
      selectedId: _avatarIds[index],
      canUse: store.canUseAvatar,
      storeAvailable: store.availability != StoreAvailability.unavailable,
    );
    if (!mounted || picked == null) return;
    switch (picked) {
      case AvatarPickerLocked(:final id):
        await _openLockedSheet(index, id);
      case AvatarPicked(:final id):
        _takeAvatar(index, id);
    }
  }

  void _takeAvatar(int index, String id) {
    if (index >= _avatarIds.length || id == _avatarIds[index]) return;
    setState(() => _avatarIds[index] = id);
    _notifyPlayersChanged();
  }

  /// The same sheet as the profile's, without the trial: a table seat only
  /// ever uses packs this phone owns.
  Future<void> _openLockedSheet(int index, String avatarId) async {
    final router = GoRouter.of(context);
    final atOpen = index < _avatarIds.length ? _avatarIds[index] : null;
    final outcome = await showLockedAvatarSheet(
      context,
      avatarId: avatarId,
      storeService: widget.storeService,
      analytics: widget.analytics ?? resolveAnalyticsService(),
    );
    if (!mounted || outcome == null) return;
    switch (outcome) {
      case LockedAvatarOutcome.openStore:
        // push, not go: this form keeps every name typed so far.
        await router.push<void>(
          AppRoutes.store,
          extra: StoreSource.avatarPicker,
        );
      case LockedAvatarOutcome.usable:
        // The seat takes it only if it still shows what it showed before.
        if (index < _avatarIds.length &&
            _avatarIds[index] == atOpen &&
            widget.storeService.current.canUseAvatar(avatarId)) {
          _takeAvatar(index, avatarId);
        }
    }
  }

  @override
  void dispose() {
    for (var controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.of(context).surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              FaIcon(
                FontAwesomeIcons.users,
                color: AppColors.primary,
                size: isTablet ? 24 : 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  context.l10n.enterPlayerNames,
                  style: TextStyle(
                    color: AppColors.of(context).textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: isTablet ? 22 : 18,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            context.l10n.enterPlayerNamesHelp,
            style: TextStyle(
              color: AppColors.of(context).textSecondary,
              fontSize: isTablet ? 16 : 14,
            ),
          ),
          const SizedBox(height: 20),
          ...List.generate(
            widget.maxPlayers,
            (index) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextField(
                controller: _controllers[index],
                decoration: InputDecoration(
                  labelText: context.l10n.playerNumber(index + 1),
                  labelStyle: TextStyle(
                    color: AppColors.of(context).textSecondary,
                  ),
                  hintText: context.l10n.enterName,
                  hintStyle: TextStyle(
                    color: AppColors.of(
                      context,
                    ).textSecondary.withValues(alpha: 0.5),
                  ),
                  prefixIcon: Semantics(
                    button: true,
                    label: context.l10n.changeAvatar,
                    excludeSemantics: true,
                    onTap: () => _pickAvatar(index),
                    child: GestureDetector(
                      key: Key('local-avatar-$index'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _pickAvatar(index),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: PlayerAvatar(
                          name: _playerNames[index],
                          size: 40,
                          avatarId: _avatarIds[index],
                        ),
                      ),
                    ),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: AppColors.primary.withValues(alpha: 0.3),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppColors.primary, width: 2),
                  ),
                  filled: true,
                  fillColor: AppColors.of(context).inputFill,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
                textCapitalization: TextCapitalization.words,
                style: TextStyle(
                  fontSize: isTablet ? 18 : 16,
                  color: AppColors.of(context).textPrimary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                FaIcon(
                  FontAwesomeIcons.circleInfo,
                  size: 16,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.l10n.minimumPlayersHelp,
                    style: TextStyle(
                      color: AppColors.of(context).textSecondary,
                      fontSize: isTablet ? 14 : 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
