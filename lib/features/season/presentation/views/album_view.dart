import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/season/domain/entities/season_album.dart';
import 'package:guess_party/features/season/domain/entities/season_snapshot.dart';
import 'package:guess_party/features/season/presentation/cubit/season_cubit.dart';
import 'package:guess_party/features/season/presentation/widgets/album_card.dart';
import 'package:guess_party/features/season/presentation/widgets/season_notice.dart';
import 'package:guess_party/features/season/presentation/widgets/season_top_bar.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:guess_party/features/season/presentation/season_palette.dart';

/// The seasons a player completed. [friendId] null is the signed-in player's
/// own album, drawn from the season snapshot; otherwise it is that friend's,
/// asked from the server once. [name] and [avatarId] are the person shown at
/// the top, whose face wears the Royal ring as in the drawing.
class AlbumView extends StatefulWidget {
  const AlbumView({
    super.key,
    required this.userId,
    required this.name,
    this.avatarId,
    this.friendId,
    this.frame = FrameId.plain,
  });

  final String userId;
  final String name;
  final String? avatarId;
  final String? friendId;

  /// The frame a friend wears, drawn around their face. The own album shows
  /// the Royal ring once it is owned.
  final FrameId frame;

  @override
  State<AlbumView> createState() => _AlbumViewState();
}

class _AlbumViewState extends State<AlbumView> {
  SeasonAlbum? _friend;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    if (widget.friendId == null) {
      unawaited(context.read<SeasonCubit>().sync());
    } else {
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    final friendId = widget.friendId!;
    setState(() => _failed = false);
    final result = await context.read<SeasonCubit>().friendAlbum(friendId);
    if (!mounted) return;
    setState(
      () => result.fold((_) => _failed = true, (album) => _friend = album),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    return Scaffold(
      backgroundColor: colors.background,
      body: widget.friendId == null
          ? BlocBuilder<SeasonCubit, SeasonState>(
              builder: (context, state) {
                final snapshot = state.snapshot;
                if (snapshot == null) {
                  return SeasonNotice(
                    title: l10n.seasonAlbumTitle,
                    loading: state.isLoading,
                    message: state.isLoading ? null : l10n.seasonUnavailable,
                    action: state.isLoading ? null : l10n.retry,
                    onAction: () =>
                        unawaited(context.read<SeasonCubit>().sync()),
                  );
                }
                return _page(
                  SeasonAlbum.of(snapshot),
                  [
                    for (final season in snapshot.seasons)
                      if (season.status == SeasonStatus.upcoming) season,
                  ],
                  snapshot.ownsFrame(FrameId.royal.name)
                      ? FrameId.royal
                      : FrameId.plain,
                );
              },
            )
          : _friendPage(),
    );
  }

  Widget _friendPage() {
    final l10n = context.l10n;
    final album = _friend;
    if (album != null) return _page(album, const [], widget.frame);
    return SeasonNotice(
      title: l10n.seasonAlbumTitle,
      loading: !_failed,
      message: _failed ? l10n.seasonAlbumUnavailable : null,
      action: _failed ? l10n.retry : null,
      onAction: () => unawaited(_load()),
    );
  }

  Widget _page(SeasonAlbum album, List<Season> upcoming, FrameId frame) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 18),
                SeasonTopBar(
                  button: colors.surface,
                  foreground: colors.textPrimary,
                  title: l10n.seasonAlbumTitle,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Summary(
                        userId: widget.userId,
                        name: widget.name,
                        avatarId: widget.avatarId,
                        frame: frame,
                      ),
                      for (final season in album.seasons)
                        AlbumCard(season: season),
                      for (final season in upcoming)
                        UpcomingAlbumCard(season: season),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The person, in the frame they wear.
class _Summary extends StatelessWidget {
  const _Summary({
    required this.userId,
    required this.name,
    required this.avatarId,
    required this.frame,
  });

  final String userId;
  final String name;
  final String? avatarId;
  final FrameId frame;

  static const _blue = Color(0xFF1C4D8D);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      key: const Key('album-summary'),
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: _blue,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Row(
        spacing: 14,
        children: [
          SizedBox.square(
            dimension: 74,
            child: Center(
              child: ExcludeSemantics(
                child: PlayerAvatar(
                  name: name,
                  size: 52,
                  avatarId: AvatarCatalog.resolve(avatarId, seed: userId),
                  frameId: frame,
                ),
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: seasonText(
                    context,
                    size: 20,
                    weight: 800,
                    color: Colors.white,
                  ),
                ),
                Text(
                  l10n.seasonAlbumTagline,
                  style: seasonText(
                    context,
                    size: 15,
                    color: const Color(0xFFDBE2EF),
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
