import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/features/home/presentation/cubit/home_cubit.dart';
import 'package:guess_party/features/home/presentation/cubit/home_state.dart';
import 'package:guess_party/features/rewards/domain/entities/rewards_snapshot.dart';
import 'package:guess_party/features/rewards/presentation/cubit/rewards_cubit.dart';
import 'package:guess_party/features/rewards/presentation/views/widgets/reward_celebration_sheet.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/frame_id.dart';

/// Shows the rewards the player has just earned, one after the other, as
/// soon as Home is in front: [active] says it is (the Play tab, nothing
/// pushed over it, the app in the foreground). While it is false a reward
/// waits in [RewardsCubit]; nothing is shown over a room, a game, a role, a
/// vote or the rules.
class RewardCelebrationHost extends StatefulWidget {
  const RewardCelebrationHost({
    super.key,
    required this.active,
    required this.child,
  });

  final bool active;
  final Widget child;

  @override
  State<RewardCelebrationHost> createState() => _RewardCelebrationHostState();
}

class _RewardCelebrationHostState extends State<RewardCelebrationHost> {
  RewardsCubit? _rewards;
  StreamSubscription<RewardsState>? _changes;
  bool _showing = false;
  bool _scheduled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final rewards = context.read<RewardsCubit?>();
    if (rewards == _rewards) return;
    unawaited(_changes?.cancel());
    _rewards = rewards;
    _changes = rewards?.stream.listen((_) => _schedule());
    _schedule();
  }

  @override
  void didUpdateWidget(RewardCelebrationHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) _schedule();
  }

  @override
  void dispose() {
    unawaited(_changes?.cancel());
    super.dispose();
  }

  /// One look per frame, after the build that changed things is over.
  void _schedule() {
    if (_scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (mounted) unawaited(_showNext());
    });
  }

  Future<void> _showNext() async {
    final rewards = _rewards;
    if (_showing || !widget.active || rewards == null) return;
    final reward = rewards.state.celebrations.firstOrNull;
    final home = context.read<HomeCubit?>()?.state;
    if (reward == null || home is! HomeLoaded) return;
    final user = home.userInfo;
    _showing = true;
    final use = await showRewardCelebration(
      context,
      reward: reward,
      name: user.username,
      avatarId: AvatarCatalog.resolve(
        rewards.snapshotFor(user.id)?.avatarId ?? user.avatarId,
        seed: user.id,
      ),
    );
    _showing = false;
    // Another account may have signed in while the sheet was open.
    final stillTheHead = rewards.state.celebrations.firstOrNull == reward;
    // Shown once: "later" and a dismissal drop it as well.
    if (stillTheHead) rewards.acknowledgeCelebration();
    if (use == true && stillTheHead) {
      unawaited(
        reward.id == RewardId.a49
            ? rewards.selectFlame(true)
            : rewards.selectFrame(FrameId.fromId(reward.id.name)),
      );
    }
    if (mounted) _schedule();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
