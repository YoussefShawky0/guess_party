import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/features/season/presentation/cubit/season_cubit.dart';
import 'package:guess_party/shared/design/name_color.dart';

/// Builds a place that shows the account owner's own name in the colour the
/// owner has switched on. Plain while seasons are missing or not loaded.
class OwnNameColorBuilder extends StatelessWidget {
  const OwnNameColorBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, NameColor color) builder;

  @override
  Widget build(BuildContext context) {
    final season = context.read<SeasonCubit?>();
    if (season == null) return builder(context, NameColor.none);
    return BlocBuilder<SeasonCubit, SeasonState>(
      bloc: season,
      buildWhen: (before, after) =>
          before.snapshot?.nameColor != after.snapshot?.nameColor,
      builder: (context, state) =>
          builder(context, NameColor.fromId(state.snapshot?.nameColor)),
    );
  }
}
