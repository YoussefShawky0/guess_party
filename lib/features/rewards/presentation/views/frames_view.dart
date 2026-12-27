import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/rewards/domain/entities/rewards_snapshot.dart';
import 'package:guess_party/features/rewards/presentation/cubit/rewards_cubit.dart';
import 'package:guess_party/features/rewards/presentation/views/widgets/flame_card.dart';
import 'package:guess_party/features/rewards/presentation/views/widgets/frame_tile.dart';
import 'package:guess_party/features/rewards/presentation/views/widgets/name_color_choice.dart';
import 'package:guess_party/features/season/domain/repositories/season_repository.dart';
import 'package:guess_party/features/season/presentation/cubit/season_cubit.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/shared/design/name_color.dart';
import 'package:guess_party/shared/design/page_header.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:guess_party/shared/widgets/error_snackbar.dart';

/// "Your frame": the player's face with the frame in use, the frames to earn
/// by playing, the crowns that are coming and the flame picture.
///
/// Everything is read from [RewardsCubit]. Without an answer from the server
/// the frames are shown locked with a retry line, and nothing else changes.
class FramesView extends StatefulWidget {
  const FramesView({
    super.key,
    required this.userId,
    required this.name,
    this.avatarId,
  });

  final String userId;
  final String name;

  /// The avatar saved on the account, used until the server answers.
  final String? avatarId;

  @override
  State<FramesView> createState() => _FramesViewState();
}

class _FramesViewState extends State<FramesView> {
  /// Set at once, before the cubit says it is saving, so that two taps in the
  /// same frame cannot start two saves.
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    unawaited(context.read<RewardsCubit>().refresh());
  }

  Future<void> _save(
    Future<void> Function(RewardsCubit cubit) request,
    bool Function(RewardsSnapshot? snapshot) applied,
  ) async {
    if (_saving) return;
    final cubit = context.read<RewardsCubit>();
    setState(() => _saving = true);
    try {
      await request(cubit);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (!mounted || applied(cubit.state.snapshot)) return;
    ErrorSnackBar.show(context, context.l10n.framesSaveFailed);
  }

  void _selectFrame(FrameId frame) => unawaited(
    _save((cubit) => cubit.selectFrame(frame), (it) => it?.frameId == frame),
  );

  void _selectNameColor(NameColor color) => unawaited(_saveExtras(color));

  Future<void> _saveExtras(NameColor color) async {
    if (_saving) return;
    final cubit = context.read<SeasonCubit>();
    setState(() => _saving = true);
    SeasonRefusal? refusal;
    try {
      refusal = await cubit.setExtras(nameColor: color.name);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (!mounted || refusal == null) return;
    ErrorSnackBar.show(context, context.l10n.framesSaveFailed);
  }

  void _toggleFlame(bool enabled) => unawaited(
    _save(
      (cubit) => cubit.selectFlame(enabled),
      (it) => it?.flameEquipped == enabled,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Scaffold(
      backgroundColor: colors.background,
      body: BlocBuilder<RewardsCubit, RewardsState>(
        builder: (context, state) {
          final snapshot = state.snapshot;
          final avatarId = AvatarCatalog.resolve(
            snapshot?.avatarId ?? widget.avatarId,
            seed: widget.userId,
          );
          final canChoose = snapshot != null && !_saving && !state.isSaving;
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Stage(
                  name: widget.name,
                  avatarId: avatarId,
                  frame: snapshot?.frameId ?? FrameId.plain,
                ),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        18,
                        0,
                        18,
                        24 + MediaQuery.paddingOf(context).bottom,
                      ),
                      child: _Body(
                        name: widget.name,
                        avatarId: avatarId,
                        snapshot: snapshot,
                        loading: state.isLoading,
                        canChoose: canChoose,
                        onFrame: _selectFrame,
                        onFlame: _toggleFlame,
                        onNameColor: _selectNameColor,
                        onRetry: () =>
                            unawaited(context.read<RewardsCubit>().refresh()),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// The blue top: back button and title, the face wearing the chosen frame, the
/// name. It always keeps the room of a frame, so it does not jump when the
/// choice changes.
class _Stage extends StatelessWidget {
  const _Stage({
    required this.name,
    required this.avatarId,
    required this.frame,
  });

  final String name;
  final String avatarId;
  final FrameId frame;

  static const double _face = 98;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.stageTalk,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(34)),
        ),
        child: Padding(
          padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                children: [
                  // The stage is blue in both themes, so the title row uses
                  // the dark colours of the theme.
                  Theme(
                    data: theme.copyWith(
                      extensions: const [AppColorsTheme.dark, GameTokens.dark],
                    ),
                    child: PageHeader(
                      title: context.l10n.framesTitle,
                      buttonColor: AppColors.surface,
                      foregroundColor: Colors.white,
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(
                      vertical: PlayerAvatar.roomFor(_face, FrameId.laurel),
                    ),
                    child: Semantics(
                      label: '$name, ${context.l10n.frameName(frame)}',
                      excludeSemantics: true,
                      child: PlayerAvatar(
                        key: const Key('frames-header-avatar'),
                        name: name,
                        size: _face,
                        avatarId: avatarId,
                        frameId: frame,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
                    child: Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontSize: 22,
                        height: 1.2,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.name,
    required this.avatarId,
    required this.snapshot,
    required this.loading,
    required this.canChoose,
    required this.onFrame,
    required this.onFlame,
    required this.onNameColor,
    required this.onRetry,
  });

  final String name;
  final String avatarId;
  final RewardsSnapshot? snapshot;
  final bool loading;
  final bool canChoose;
  final ValueChanged<FrameId> onFrame;
  final ValueChanged<bool> onFlame;
  final ValueChanged<NameColor> onNameColor;
  final VoidCallback onRetry;

  FrameId get _current => snapshot?.frameId ?? FrameId.plain;

  Widget _tile(
    BuildContext context,
    FrameId frame, {
    required String title,
    required String caption,
    String? spoken,
    bool dimmed = false,
    double? progress,
    VoidCallback? onTap,
  }) => FrameTile(
    key: Key('frame-tile-${frame.name}'),
    frame: frame,
    playerName: name,
    avatarId: avatarId,
    title: title,
    caption: caption,
    spoken: spoken,
    inUse: frame == _current,
    dimmed: dimmed,
    progress: progress,
    onTap: onTap,
  );

  Widget _plain(BuildContext context) {
    final l10n = context.l10n;
    final inUse = _current == FrameId.plain;
    return _tile(
      context,
      FrameId.plain,
      title: l10n.framePlain,
      caption: inUse ? l10n.framesInUse : l10n.badgeYours,
      onTap: canChoose && !inUse ? () => onFrame(FrameId.plain) : null,
    );
  }

  Widget _earned(BuildContext context, RewardId id, FrameId frame) {
    final l10n = context.l10n;
    final item = snapshot?.item(id);
    final owned = item != null && item.owned;
    final inUse = owned && _current == frame;
    if (owned) {
      return _tile(
        context,
        frame,
        title: l10n.frameName(frame),
        caption: inUse ? l10n.framesInUse : l10n.badgeYours,
        onTap: canChoose && !inUse ? () => onFrame(frame) : null,
      );
    }
    final String? progress = item == null || item.target <= 0
        ? null
        : switch (id) {
            RewardId.laurel => l10n.framesGamesProgress(
              item.progress,
              item.target,
            ),
            _ => l10n.framesWeeksProgress(item.progress, item.target),
          };
    return _tile(
      context,
      frame,
      title: l10n.frameName(frame),
      caption: progress ?? l10n.framesLocked,
      spoken: [l10n.framesLocked, ?progress].join(', '),
      dimmed: true,
      progress: item == null || item.target <= 0
          ? null
          : item.progress / item.target,
    );
  }

  Widget _soon(BuildContext context, FrameId frame) {
    final l10n = context.l10n;
    return _tile(
      context,
      frame,
      title: l10n.frameName(frame),
      caption: l10n.framesSoon,
      spoken: '${l10n.framesLocked}, ${l10n.framesSoon}',
      dimmed: true,
    );
  }

  /// The Royal frame of the month road. Only while seasons are available:
  /// worn when owned, otherwise locked with where it comes from.
  Widget _royalSection(BuildContext context) {
    final season = context.read<SeasonCubit?>();
    if (season == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    return BlocBuilder<SeasonCubit, SeasonState>(
      bloc: season,
      builder: (context, state) {
        final seasons = state.snapshot;
        if (seasons == null) return const SizedBox.shrink();
        final owned = seasons.ownsFrame(FrameId.royal.name);
        final inUse = owned && _current == FrameId.royal;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(title: l10n.seasonRoadTitle),
            _row([
              _tile(
                context,
                FrameId.royal,
                title: l10n.frameName(FrameId.royal),
                caption: !owned
                    ? l10n.seasonStep20
                    : inUse
                    ? l10n.framesInUse
                    : l10n.badgeYours,
                spoken: owned
                    ? null
                    : '${l10n.framesLocked}, ${l10n.seasonStep20}',
                dimmed: !owned,
                onTap: owned && canChoose && !inUse
                    ? () => onFrame(FrameId.royal)
                    : null,
              ),
              const SizedBox.shrink(),
              const SizedBox.shrink(),
            ]),
          ],
        );
      },
    );
  }

  /// The name colour. Only while seasons are available.
  Widget _nameColorSection(BuildContext context) {
    final season = context.read<SeasonCubit?>();
    if (season == null) return const SizedBox.shrink();
    return BlocBuilder<SeasonCubit, SeasonState>(
      bloc: season,
      builder: (context, state) {
        final seasons = state.snapshot;
        if (seasons == null) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(title: context.l10n.seasonNameColorTitle),
            NameColorChoice(
              current: NameColor.fromId(seasons.nameColor),
              ownsGold: seasons.extras.contains(NameColor.gold.name),
              onChoose: !state.isSaving ? (color) => onNameColor(color) : null,
            ),
          ],
        );
      },
    );
  }

  Widget _row(List<Widget> tiles) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [for (final tile in tiles) Expanded(child: tile)],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final flame = snapshot?.item(RewardId.a49);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (snapshot == null && !loading)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Column(
              key: const Key('frames-unavailable'),
              children: [
                Text(
                  l10n.framesUnavailable,
                  textAlign: TextAlign.center,
                  style: softText(context, size: 14),
                ),
                TextButton(onPressed: onRetry, child: Text(l10n.retry)),
              ],
            ),
          ),
        _Header(title: l10n.framesEarnSection, note: l10n.framesOnlineOnly),
        _row([
          _plain(context),
          _earned(context, RewardId.laurel, FrameId.laurel),
          _earned(context, RewardId.moon, FrameId.moon),
        ]),
        _Header(
          title: l10n.framesPackSection,
          note: l10n.framesSoon,
          noteColor: Theme.of(context).brightness == Brightness.dark
              ? frameGold(context)
              : AppColors.of(context).textSecondary,
        ),
        _row([
          _soon(context, FrameId.crown),
          _soon(context, FrameId.ice),
          _soon(context, FrameId.flowers),
        ]),
        _royalSection(context),
        _nameColorSection(context),
        _Header(title: l10n.framesFlameSection),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: FlameCard(
            key: const Key('flame-card'),
            snapshot: snapshot,
            playerName: name,
            onToggle: canChoose && flame != null && flame.owned
                ? () => onFlame(!snapshot!.flameEquipped)
                : null,
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.title, this.note, this.noteColor});

  final String title;
  final String? note;
  final Color? noteColor;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(
      context,
    ).textTheme.headlineSmall?.copyWith(fontSize: 19);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        spacing: 8,
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: style?.copyWith(
                  color: AppColors.of(context).textPrimary,
                ),
              ),
            ),
          ),
          if (note != null)
            Text(
              note!,
              style: softText(context, size: 15, weight: 700, color: noteColor),
            ),
        ],
      ),
    );
  }
}
