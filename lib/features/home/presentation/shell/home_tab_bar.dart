import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:guess_party/features/home/domain/entities/user_info.dart';
import 'package:guess_party/features/home/presentation/cubit/home_cubit.dart';
import 'package:guess_party/features/home/presentation/cubit/home_state.dart';
import 'package:guess_party/features/stats/domain/badge_summary.dart';
import 'package:guess_party/features/stats/presentation/cubit/badge_summary_cubit.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/feature_icon.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:guess_party/shared/design/press_area.dart';
import 'package:guess_party/shared/design/soft_text.dart';

import 'shell_tab.dart';

class HomeTabBar extends StatelessWidget {
  const HomeTabBar({
    super.key,
    required this.selected,
    required this.onTap,
    this.frameId = FrameId.plain,
  });

  final HomeTab selected;
  final ValueChanged<HomeTab> onTap;

  /// Around the player's face on the last tab. It needs no layout room: the
  /// 29 px face sits in a 38 px slot under 8 px of padding, and Material does
  /// not clip.
  final FrameId frameId;

  @override
  Widget build(BuildContext context) {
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
        child: Stack(
          children: [
            Positioned.fill(child: _pill(context)),
            Row(children: _items(context, pending, user, dot)),
          ],
        ),
      ),
    );
  }

  /// The selected pill: one shape that slides to the new tab (none with
  /// reduced motion), under the icons.
  Widget _pill(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return ExcludeSemantics(
      child: IgnorePointer(
        child: AnimatedAlign(
          key: const Key('home-tab-pill'),
          alignment: AlignmentDirectional(
            -1 + 2 * selected.index / (HomeTab.values.length - 1),
            -1,
          ),
          duration: still ? Duration.zero : const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          child: FractionallySizedBox(
            widthFactor: 1 / HomeTab.values.length,
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const SizedBox(
                    key: Key('home-tab-pill-shape'),
                    width: 62,
                    height: 38,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _items(
    BuildContext context,
    int pending,
    UserInfo? user,
    bool dot,
  ) {
    final l10n = context.l10n;
    return [
      _item(
        context,
        HomeTab.play,
        l10n.tabPlay,
        const FeatureIcon(GameFeature.mask, size: 29),
      ),
      _item(
        context,
        HomeTab.arena,
        l10n.arenaTitle,
        const FeatureIcon(GameFeature.cup, size: 29),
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
          child: const FeatureIcon(GameFeature.friends, size: 29),
        ),
        key: const Key('home-friends-button'),
        detail: pending > 0 ? l10n.friendsEntryRequestsTooltip(pending) : null,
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
          size: 29,
          frameId: frameId,
        ),
        key: const Key('home-profile-chip'),
        detail: dot ? l10n.profileSecureTitle : null,
      ),
    ];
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
        child: PressArea(
          onTap: () => onTap(tab),
          focusColor: colors.textPrimary,
          focusRadius: 20,
          builder: (context, pressed) => ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(0, 8, 0, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PressScale(
                    pressed: pressed,
                    child: SizedBox(
                      width: 62,
                      height: 38,
                      child: Center(child: icon),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    // The variable font follows fontVariations, not fontWeight.
                    style: active
                        ? Theme.of(context).textTheme.headlineSmall!.copyWith(
                            fontSize: 13,
                            height: 1.4,
                            color: colors.textPrimary,
                          )
                        : softText(context, weight: 600),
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
