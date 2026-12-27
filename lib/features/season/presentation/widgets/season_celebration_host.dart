import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/features/home/presentation/cubit/home_cubit.dart';
import 'package:guess_party/features/home/presentation/cubit/home_state.dart';
import 'package:guess_party/features/rewards/presentation/cubit/rewards_cubit.dart';
import 'package:guess_party/features/season/presentation/cubit/season_cubit.dart';
import 'package:guess_party/features/season/presentation/season_wear.dart';
import 'package:guess_party/features/season/presentation/widgets/season_celebration_sheet.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/frame_id.dart';

/// Shows the road prizes and the legendary the player has just won, one after
/// the other, as soon as Home is in front ([active], like the host of the
/// reward celebrations). Until then they wait in [SeasonCubit]: nothing is
/// shown over a room, a game or any other page, and the plain daily coins are
/// never shown here at all.
///
/// Reward celebrations go first, so two sheets never meet.
class SeasonCelebrationHost extends StatefulWidget {
  const SeasonCelebrationHost({
    super.key,
    required this.active,
    required this.child,
  });

  final bool active;
  final Widget child;

  @override
  State<SeasonCelebrationHost> createState() => _SeasonCelebrationHostState();
}

class _SeasonCelebrationHostState extends State<SeasonCelebrationHost> {
  SeasonCubit? _season;
  RewardsCubit? _rewards;
  final _changes = <StreamSubscription<Object?>>[];
  bool _showing = false;
  bool _scheduled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final season = context.read<SeasonCubit?>();
    final rewards = context.read<RewardsCubit?>();
    if (season == _season && rewards == _rewards) return;
    for (final change in _changes) {
      unawaited(change.cancel());
    }
    _changes.clear();
    _season = season;
    _rewards = rewards;
    for (final stream in [season?.stream, rewards?.stream]) {
      if (stream != null) _changes.add(stream.listen((_) => _schedule()));
    }
    _schedule();
  }

  @override
  void didUpdateWidget(SeasonCelebrationHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) _schedule();
  }

  @override
  void dispose() {
    for (final change in _changes) {
      unawaited(change.cancel());
    }
    super.dispose();
  }

  void _schedule() {
    if (_scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (mounted) unawaited(_showNext());
    });
  }

  Future<void> _showNext() async {
    final season = _season;
    if (_showing || !widget.active || season == null) return;
    if (_rewards?.state.celebrations.isNotEmpty ?? false) return;
    final celebration = season.state.celebrations.firstOrNull;
    final homeCubit = context.read<HomeCubit?>();
    final home = homeCubit?.state;
    if (celebration == null || homeCubit == null || home is! HomeLoaded) return;
    final user = home.userInfo;
    _showing = true;
    final use = await showSeasonCelebration(
      context,
      celebration: celebration,
      name: user.username,
      avatarId: AvatarCatalog.resolve(user.avatarId, seed: user.id),
    );
    _showing = false;
    // Another account may have signed in while the sheet was open.
    final stillTheHead = season.state.celebrations.firstOrNull == celebration;
    if (stillTheHead) season.acknowledgeCelebration();
    if (use == true && stillTheHead) {
      await _use(celebration, homeCubit, user.id);
    }
    if (mounted) _schedule();
  }

  Future<void> _use(
    SeasonCelebration celebration,
    HomeCubit homeCubit,
    String userId,
  ) async {
    final rewards = _rewards;
    if (celebration.isLegendary) {
      final item = _season?.state.snapshot
          ?.season(celebration.seasonId)
          ?.item(celebration.itemId!);
      if (item == null || !item.owned) return;
      await wearOwnedAvatar(
        item.lookId,
        userId: userId,
        save: homeCubit.changeAvatar,
        rewards: rewards,
      );
    } else {
      await rewards?.selectFrame(FrameId.royal);
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
