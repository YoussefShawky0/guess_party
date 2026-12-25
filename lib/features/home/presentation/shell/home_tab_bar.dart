import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:guess_party/features/home/presentation/cubit/home_cubit.dart';
import 'package:guess_party/features/home/presentation/cubit/home_state.dart';
import 'package:guess_party/features/stats/domain/badge_summary.dart';
import 'package:guess_party/features/stats/presentation/cubit/badge_summary_cubit.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/feature_icon.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

import 'shell_tab.dart';

class HomeTabBar extends StatelessWidget {
  const HomeTabBar({super.key, required this.selected, required this.onTap});

  final HomeTab selected;
  final ValueChanged<HomeTab> onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final pending = context.select(
      (FriendsCubit cubit) => cubit.state.pendingCount,
    );
    final user = context.select(
      (HomeCubit cubit) => switch (cubit.state) {
        HomeLoaded(:final userInfo) => userInfo,
        _ => null,
      },
    );
    final played = context.select((BadgeSummaryCubit cubit) {
      final BadgeSummary? summary = cubit.state;
      return (summary?.gamesPlayed ?? 0) > 0;
    });
    final dot = played && (user?.canSecure ?? false);

    return Material(
      key: const Key('home-tab-bar'),
      color: colors.surface,
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            _item(
              context,
              HomeTab.play,
              l10n.tabPlay,
              const FeatureIcon(GameFeature.mask, size: 28),
            ),
            _item(
              context,
              HomeTab.arena,
              l10n.arenaTitle,
              const FeatureIcon(GameFeature.cup, size: 28),
            ),
            _item(
              context,
              HomeTab.crew,
              l10n.tabCrew,
              Badge(
                key: const Key('home-friends-badge'),
                isLabelVisible: pending > 0,
                backgroundColor: AppColors.error,
                label: Text(
                  '$pending',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                child: const FeatureIcon(GameFeature.friends, size: 28),
              ),
              key: const Key('home-friends-button'),
              detail: pending > 0
                  ? l10n.friendsEntryRequestsTooltip(pending)
                  : null,
            ),
            _item(
              context,
              HomeTab.me,
              l10n.profileTabTitle,
              PlayerAvatar(
                name: user?.username ?? '',
                avatarId: user == null
                    ? AvatarCatalog.defaultFor('')
                    : AvatarCatalog.resolve(user.avatarId, seed: user.id),
                showDot: dot,
                size: 28,
              ),
              key: const Key('home-profile-chip'),
              detail: dot ? l10n.profileSecureTitle : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _item(
    BuildContext context,
    HomeTab tab,
    String label,
    Widget icon, {
    Key? key,
    String? detail,
  }) {
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final active = selected == tab;
    final position = MaterialLocalizations.of(
      context,
    ).tabLabel(tabIndex: tab.index + 1, tabCount: HomeTab.values.length);
    return Expanded(
      child: Semantics(
        key: key ?? Key('home-tab-${tab.name}'),
        selected: active,
        button: true,
        label: [label, ?detail, position].join(', '),
        onTap: () => onTap(tab),
        excludeSemantics: true,
        child: InkWell(
          onTap: () => onTap(tab),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: tokens.spacing.xs),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 56,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: active ? AppColors.primary : null,
                      borderRadius: BorderRadius.circular(tokens.radius.pill),
                    ),
                    child: icon,
                  ),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelLarge!.copyWith(
                      fontSize: 13,
                      fontWeight: active ? FontWeight.w800 : FontWeight.w700,
                      color: active ? colors.textPrimary : colors.textSecondary,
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
