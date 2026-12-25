import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/features/challenges/domain/entities/weekly_challenges.dart';
import 'package:guess_party/features/challenges/domain/repositories/challenges_repository.dart';
import 'package:guess_party/features/challenges/presentation/cubit/challenges_cubit.dart';
import 'package:guess_party/features/cups/domain/entities/cup_summary.dart';
import 'package:guess_party/features/cups/domain/repositories/cups_repository.dart';
import 'package:guess_party/features/cups/presentation/cubit/cups_cubit.dart';
import 'package:guess_party/features/friends/presentation/cubit/friend_invites_cubit.dart';
import 'package:guess_party/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:guess_party/features/home/presentation/cubit/home_cubit.dart';
import 'package:guess_party/features/home/presentation/shell/home_shell.dart';
import 'package:guess_party/features/home/presentation/shell/shell_tab.dart';
import 'package:guess_party/features/stats/presentation/cubit/badge_summary_cubit.dart';

import '../features/friends/views/friends_view_fakes.dart';

class TestChallengesRepository implements ChallengesRepository {
  int loads = 0;
  WeeklyChallenges? data;

  @override
  ResultFuture<WeeklyChallenges> sync() async {
    loads++;
    return data == null ? const Left(failure) : Right(data!);
  }
}

class TestCupsRepository extends Fake implements CupsRepository {
  int loads = 0;

  @override
  ResultFuture<MyCups> getMyCups() async {
    loads++;
    return const Right(MyCups(running: [], finished: []));
  }
}

GoRouter testHomeShell({
  String initialLocation = AppRoutes.home,
  Map<String, Widget> tabs = const {},
  List<RouteBase> pages = const [],
  required HomeCubit home,
  required BadgeSummaryCubit badges,
  FriendsCubit? friends,
  FriendInvitesCubit? invites,
  ChallengesCubit? challenges,
  CupsCubit? cups,
  bool ownsCubits = false,
}) {
  final observer = ShellPageObserver();
  return GoRouter(
    initialLocation: initialLocation,
    observers: [observer],
    routes: [
      StatefulShellRoute.indexedStack(
        notifyRootObserver: false,
        builder: (_, _, navigation) => MultiBlocProvider(
          providers: [
            if (ownsCubits)
              BlocProvider(create: (_) => home)
            else
              BlocProvider.value(value: home),
            if (ownsCubits)
              BlocProvider(create: (_) => badges)
            else
              BlocProvider.value(value: badges),
            if (friends == null)
              BlocProvider<FriendsCubit>(
                create: (_) => FakeFriendsCubit(initial: const FriendsState()),
              )
            else if (ownsCubits)
              BlocProvider(create: (_) => friends)
            else
              BlocProvider.value(value: friends),
            if (invites != null)
              if (ownsCubits)
                BlocProvider(create: (_) => invites)
              else
                BlocProvider.value(value: invites),
            if (challenges == null)
              BlocProvider(
                create: (_) =>
                    ChallengesCubit(repository: TestChallengesRepository()),
              )
            else if (ownsCubits)
              BlocProvider(create: (_) => challenges)
            else
              BlocProvider.value(value: challenges),
            if (cups == null)
              BlocProvider(
                create: (_) => CupsCubit(repository: TestCupsRepository()),
              )
            else if (ownsCubits)
              BlocProvider(create: (_) => cups)
            else
              BlocProvider.value(value: cups),
          ],
          child: HomeShell(navigation: navigation, pages: observer),
        ),
        branches: [
          for (final path in [
            AppRoutes.home,
            AppRoutes.arena,
            AppRoutes.friends,
            AppRoutes.profile,
          ])
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: path,
                  builder: (_, _) =>
                      tabs[path] ?? Scaffold(body: Text('tab:$path')),
                ),
              ],
            ),
        ],
      ),
      ...pages,
    ],
  );
}
