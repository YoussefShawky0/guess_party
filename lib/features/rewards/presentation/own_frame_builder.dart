import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/features/rewards/presentation/cubit/rewards_cubit.dart';
import 'package:guess_party/shared/design/frame_id.dart';

/// Builds a place that shows the account owner's own face with the frame the
/// owner wears now. Plain while rewards are missing, not loaded or unknown.
class OwnFrameBuilder extends StatelessWidget {
  const OwnFrameBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, FrameId frame) builder;

  @override
  Widget build(BuildContext context) {
    final rewards = context.read<RewardsCubit?>();
    if (rewards == null) return builder(context, FrameId.plain);
    return BlocBuilder<RewardsCubit, RewardsState>(
      bloc: rewards,
      buildWhen: (before, after) =>
          before.snapshot?.frameId != after.snapshot?.frameId,
      builder: (context, state) =>
          builder(context, state.snapshot?.frameId ?? FrameId.plain),
    );
  }
}
