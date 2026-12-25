import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:guess_party/features/home/presentation/cubit/home_cubit.dart';
import 'package:guess_party/features/stats/presentation/cubit/badge_summary_cubit.dart';

/// Home's cubits, handed to the Me page when Home opens it.
class ProfileCubits {
  const ProfileCubits({required this.home, required this.badges, this.friends});

  final HomeCubit home;
  final BadgeSummaryCubit badges;

  /// Friends are an extra: Home may not have them.
  final FriendsCubit? friends;

  bool get isUsable => !home.isClosed && !badges.isClosed;
}

/// Gives the Me page its cubits.
///
/// Opened from Home, [shared] are Home's own, so the page shows what Home
/// shows at once, with no loading, and an avatar save is one save for both.
/// They stay Home's: the page never closes them.
///
/// Without them (a deep link, a restart on `/profile`) the page makes its own
/// with the `create…` functions, and closes them with itself. A parent that
/// holds the cubits (the later tab bar) can skip this widget.
class ProfileScope extends StatelessWidget {
  const ProfileScope({
    super.key,
    required this.child,
    required this.createHome,
    required this.createBadges,
    required this.createFriends,
    this.shared,
  });

  final Widget child;
  final ProfileCubits? shared;
  final HomeCubit Function() createHome;
  final BadgeSummaryCubit Function() createBadges;
  final FriendsCubit Function() createFriends;

  @override
  Widget build(BuildContext context) {
    final cubits = shared;
    if (cubits != null && cubits.isUsable) {
      final friends = cubits.friends;
      return MultiBlocProvider(
        providers: [
          BlocProvider.value(value: cubits.home),
          BlocProvider.value(value: cubits.badges),
          if (friends != null && !friends.isClosed)
            BlocProvider.value(value: friends),
        ],
        child: child,
      );
    }
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => createHome()),
        BlocProvider(create: (_) => createBadges()),
        BlocProvider(create: (_) => createFriends()),
      ],
      child: child,
    );
  }
}
